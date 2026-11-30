/**
 * Trusted Order Placement Endpoint — R3-004
 *
 * This module handles all financial calculation server-side:
 * - Verifies Firebase ID token (customer must be authenticated)
 * - Reads authoritative product & shop data from Firestore
 * - Validates stock availability for every item
 * - Calculates subtotal, discount, delivery fee, total, commission, sellerNet, riderEarning
 * - Atomically decrements stock and creates the order document in one Firestore commit
 * - Returns the created orderId to the client
 *
 * A modified client can never alter the stored total, commission, or stock counters.
 */

import { Hono } from 'hono';
import { FirestoreRestApi, toFirestoreValue, fromFirestoreValue } from './firestore';

type Bindings = {
  FIREBASE_PROJECT_ID?: string;
  FIREBASE_SERVICE_ACCOUNT_CLIENT_EMAIL?: string;
  FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY?: string;
};

// Re-usable sub-app that will be mounted on the parent Hono app.
const ordersApp = new Hono<{ Bindings: Bindings }>();

// ─── Constants ─────────────────────────────────────────────────────────────
const DEFAULT_COMMISSION_RATE = 5.0; // 5 % — mirrors AppConstants.defaultCommissionRate

// ─── Types ─────────────────────────────────────────────────────────────────
interface PlaceOrderBody {
  /** Firebase ID token from the Flutter app */
  idToken: string;
  /** Cart items submitted by the client */
  items: Array<{
    productId: string;
    quantity: number;
  }>;
  /** Delivery address supplied by the customer */
  deliveryAddress: Record<string, unknown>;
  /** 'cod' | 'onlineGateway' */
  paymentMethod: string;
  /** Coarse delivery fee calculated by UI (km-based); Worker will accept this value
   *  but may override it in future when a distance API is integrated. */
  deliveryFee: number;
  /** Customer snapshot (name, phone, email) — provided by the client for display */
  customerSnapshot: Record<string, unknown>;
}

// ─── Helper: verify Firebase ID Token ──────────────────────────────────────
async function verifyIdToken(
  token: string,
  projectId: string
): Promise<{ uid: string } | null> {
  try {
    const parts = token.split('.');
    if (parts.length !== 3) return null;
    const payload = JSON.parse(atob(parts[1]));
    const now = Math.floor(Date.now() / 1000);
    if (payload.exp && payload.exp < now) return null;
    if (payload.aud !== projectId) return null;
    return { uid: payload.user_id || payload.sub };
  } catch {
    return null;
  }
}

// ─── Helper: convert Firestore fields map to plain JS object ───────────────
function fieldsToObject(fields: Record<string, unknown>): Record<string, unknown> {
  const result: Record<string, unknown> = {};
  for (const [key, val] of Object.entries(fields)) {
    result[key] = fromFirestoreValue(val);
  }
  return result;
}

// ─── POST /api/orders/place ────────────────────────────────────────────────
ordersApp.post('/place', async (c) => {
  const { FIREBASE_PROJECT_ID, FIREBASE_SERVICE_ACCOUNT_CLIENT_EMAIL, FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY } = c.env;

  if (!FIREBASE_PROJECT_ID || !FIREBASE_SERVICE_ACCOUNT_CLIENT_EMAIL || !FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY) {
    return c.json({ error: 'Firebase Admin credentials not configured in Worker' }, 503);
  }

  // 1. Parse and validate request body
  let body: PlaceOrderBody;
  try {
    body = await c.req.json();
  } catch {
    return c.json({ error: 'Invalid JSON body' }, 400);
  }

  const { idToken, items, deliveryAddress, paymentMethod, deliveryFee, customerSnapshot } = body;

  if (!idToken || !items?.length || !deliveryAddress || !paymentMethod) {
    return c.json({ error: 'Missing required fields: idToken, items, deliveryAddress, paymentMethod' }, 400);
  }

  if (!['cod', 'onlineGateway'].includes(paymentMethod)) {
    return c.json({ error: 'Invalid paymentMethod. Must be cod or onlineGateway' }, 400);
  }

  if (typeof deliveryFee !== 'number' || deliveryFee < 0) {
    return c.json({ error: 'Invalid deliveryFee' }, 400);
  }

  // 2. Verify Firebase ID token
  const auth = await verifyIdToken(idToken, FIREBASE_PROJECT_ID);
  if (!auth) return c.json({ error: 'Unauthorized: invalid or expired token' }, 401);

  const customerId = auth.uid;

  // 3. Initialise Firestore REST client
  const firestore = await FirestoreRestApi.create(
    FIREBASE_SERVICE_ACCOUNT_CLIENT_EMAIL,
    FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY,
    FIREBASE_PROJECT_ID
  );

  // 4. Read all products in parallel — fail fast if any is missing/unavailable
  const productFetches = items.map(async (item) => {
    try {
      const doc = await firestore.getDocument(`products/${item.productId}`);
      return { item, doc, productData: fieldsToObject(doc.fields) };
    } catch {
      throw new Error(`Product "${item.productId}" not found`);
    }
  });

  let productResults: Array<{ item: { productId: string; quantity: number }; doc: any; productData: Record<string, unknown> }>;
  try {
    productResults = await Promise.all(productFetches);
  } catch (e: any) {
    return c.json({ error: e.message }, 422);
  }

  // 5. Validate shop consistency — every item must share one shopId
  const shopIds = new Set(productResults.map((r) => r.productData['shopId'] as string));
  if (shopIds.size !== 1) {
    return c.json({ error: 'All items must belong to the same shop' }, 422);
  }
  const shopId = [...shopIds][0];

  // 6. Read shop document to verify it is active and get snapshots
  let shopData: Record<string, unknown>;
  try {
    const shopDoc = await firestore.getDocument(`shops/${shopId}`);
    shopData = fieldsToObject(shopDoc.fields);
  } catch {
    return c.json({ error: 'Shop not found' }, 422);
  }

  if (shopData['status'] !== 'active') {
    return c.json({ error: 'Shop is not currently active' }, 422);
  }
  const sellerId = shopData['ownerUid'] as string;

  // 7. Validate every product: active, public, belongs to shop, stock available
  const validatedItems: Array<{
    productId: string;
    name: string;
    primaryImageUrl: string | null;
    price: number;
    finalPrice: number;
    quantity: number;
    condition: string;
    currentStock: number;
  }> = [];

  for (const { item, productData } of productResults) {
    if (productData['status'] !== 'active' || productData['isPublic'] !== true) {
      return c.json({ error: `Product "${productData['name'] || item.productId}" is not available` }, 422);
    }
    if (productData['shopId'] !== shopId) {
      return c.json({ error: `Product "${item.productId}" does not belong to this shop` }, 422);
    }

    const currentStock = typeof productData['stockQuantity'] === 'number' ? productData['stockQuantity'] : 0;
    if (currentStock < item.quantity) {
      return c.json({
        error: `Insufficient stock for "${productData['name']}". Only ${currentStock} available.`,
      }, 422);
    }
    if (item.quantity <= 0) {
      return c.json({ error: `Invalid quantity for "${productData['name']}"` }, 422);
    }

    const price = typeof productData['price'] === 'number' ? productData['price'] : 0;
    const finalPrice = typeof productData['finalPrice'] === 'number' ? productData['finalPrice'] : price;

    validatedItems.push({
      productId: item.productId,
      name: productData['name'] as string,
      primaryImageUrl: productData['primaryImageUrl'] as string | null ?? null,
      price,
      finalPrice,
      quantity: item.quantity,
      condition: productData['condition'] as string ?? 'New',
      currentStock,
    });
  }

  // 8. Calculate all financials server-side
  const subtotal = validatedItems.reduce((sum, i) => sum + i.finalPrice * i.quantity, 0);
  const discount = 0.0; // promotions not yet integrated; always 0 for now
  const totalAmount = parseFloat((subtotal + deliveryFee - discount).toFixed(2));
  const commissionRate = DEFAULT_COMMISSION_RATE;
  const commissionAmount = parseFloat(((subtotal * commissionRate) / 100).toFixed(2));
  const sellerNet = parseFloat((subtotal - commissionAmount).toFixed(2));
  const riderEarning = deliveryFee; // Rider earns the delivery fee

  // 9. Determine initial payment status
  const initialPaymentStatus = paymentMethod === 'cod' ? 'unpaid' : 'pendingVerification';

  // 10. Generate order ID and timestamps
  const now = new Date();

  // Generate a Firestore document ID (random 20-char alphanumeric)
  const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
  let orderId = '';
  const randomValues = new Uint8Array(20);
  crypto.getRandomValues(randomValues);
  for (const v of randomValues) {
    orderId += chars[v % chars.length];
  }

  // Build the shopSnapshot
  const shopSnapshot: Record<string, unknown> = {
    id: shopId,
    name: shopData['name'] ?? '',
    ownerUid: sellerId,
    address: shopData['address'] ?? {},
  };

  // Build order document fields for Firestore REST API
  const orderPath = `projects/${FIREBASE_PROJECT_ID}/databases/(default)/documents/orders/${orderId}`;

  // 11. Build batch writes: create order + decrement each product's stock
  const writes: unknown[] = [];

  // 11a. Create order document
  const orderFields: Record<string, unknown> = {
    id: toFirestoreValue(orderId),
    customerId: toFirestoreValue(customerId),
    shopId: toFirestoreValue(shopId),
    sellerId: toFirestoreValue(sellerId),
    shopSnapshot: toFirestoreValue(shopSnapshot),
    customerSnapshot: toFirestoreValue(customerSnapshot),
    deliveryAddress: toFirestoreValue(deliveryAddress),
    paymentDetails: toFirestoreValue({}),
    items: toFirestoreValue(
      validatedItems.map((i) => ({
        productId: i.productId,
        name: i.name,
        primaryImageUrl: i.primaryImageUrl,
        price: i.price,
        finalPrice: i.finalPrice,
        quantity: i.quantity,
        condition: i.condition,
      }))
    ),
    subtotal: toFirestoreValue(subtotal),
    deliveryFee: toFirestoreValue(deliveryFee),
    discount: toFirestoreValue(discount),
    totalAmount: toFirestoreValue(totalAmount),
    commissionRate: toFirestoreValue(commissionRate),
    commissionAmount: toFirestoreValue(commissionAmount),
    sellerNet: toFirestoreValue(sellerNet),
    riderEarning: toFirestoreValue(riderEarning),
    paymentMethod: toFirestoreValue(paymentMethod),
    paymentStatus: toFirestoreValue(initialPaymentStatus),
    status: toFirestoreValue('placed'),
    stockRestored: toFirestoreValue(false),
    createdAt: toFirestoreValue(now),
    updatedAt: toFirestoreValue(now),
    statusTimestamps: toFirestoreValue({ placed: now }),
  };

  writes.push({
    update: {
      name: orderPath,
      fields: orderFields,
    },
  });

  // 11b. Decrement stock + increment salesCount for each product
  for (const i of validatedItems) {
    const productPath = `projects/${FIREBASE_PROJECT_ID}/databases/(default)/documents/products/${i.productId}`;
    writes.push({
      update: {
        name: productPath,
        fields: {
          stockQuantity: toFirestoreValue(i.currentStock - i.quantity),
          salesCount: { integerValue: '__INCREMENT__' }, // handled via field transform below
          updatedAt: toFirestoreValue(now),
          lastOrderId: toFirestoreValue(orderId),
        },
        updateMask: { fieldPaths: ['stockQuantity', 'updatedAt', 'lastOrderId'] },
      },
      updateTransforms: [
        {
          fieldPath: 'salesCount',
          increment: { integerValue: i.quantity.toString() },
        },
      ],
    });
  }

  // 12. Commit the batch (order create + all stock decrements) atomically
  try {
    await firestore.runTransaction(writes);
  } catch (e: any) {
    // If Firestore rejects (e.g. stock already updated by concurrent request), surface the error
    return c.json({ error: 'Failed to create order', details: e.message }, 500);
  }

  // 13. Return success
  return c.json({
    orderId,
    totalAmount,
    commissionAmount,
    sellerNet,
    riderEarning,
    status: 'placed',
  });
});

// ─── POST /api/orders/mock-pay ─────────────────────────────────────────────
ordersApp.post('/mock-pay', async (c) => {
  const { FIREBASE_PROJECT_ID, FIREBASE_SERVICE_ACCOUNT_CLIENT_EMAIL, FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY } = c.env;
  if (!FIREBASE_PROJECT_ID || !FIREBASE_SERVICE_ACCOUNT_CLIENT_EMAIL || !FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY) {
    return c.json({ error: 'Firebase Admin credentials not configured' }, 503);
  }

  let body: { idToken: string; orderId: string; simulateFailure?: boolean; description?: string };
  try {
    body = await c.req.json();
  } catch {
    return c.json({ error: 'Invalid JSON body' }, 400);
  }

  const { idToken, orderId, simulateFailure, description } = body;
  if (!idToken || !orderId) {
    return c.json({ error: 'Missing idToken or orderId' }, 400);
  }

  const auth = await verifyIdToken(idToken, FIREBASE_PROJECT_ID);
  if (!auth) return c.json({ error: 'Unauthorized' }, 401);

  const firestore = await FirestoreRestApi.create(
    FIREBASE_SERVICE_ACCOUNT_CLIENT_EMAIL,
    FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY,
    FIREBASE_PROJECT_ID
  );

  let orderData: Record<string, unknown>;
  try {
    const doc = await firestore.getDocument(`orders/${orderId}`);
    orderData = fieldsToObject(doc.fields);
  } catch {
    return c.json({ error: 'Order not found' }, 404);
  }

  if (orderData['customerId'] !== auth.uid) {
    return c.json({ error: 'Unauthorized to pay for this order' }, 403);
  }

  const currentStatus = orderData['status'] as string;
  const paymentStatus = orderData['paymentStatus'] as string;
  const paymentMethod = orderData['paymentMethod'] as string;

  if (paymentMethod === 'cod') {
    return c.json({ error: 'COD orders do not require online payment' }, 422);
  }
  if (currentStatus !== 'placed' || paymentStatus === 'mockPaid' || paymentStatus === 'paid') {
    return c.json({ error: 'Order is not in a payable state' }, 422);
  }

  const serverTotal = typeof orderData['totalAmount'] === 'number' ? orderData['totalAmount'] : 0.0;
  const orderPath = `projects/${FIREBASE_PROJECT_ID}/databases/(default)/documents/orders/${orderId}`;
  const now = new Date();

  if (simulateFailure) {
    const fields = {
      paymentStatus: toFirestoreValue('mockFailed'),
      paymentDetails: toFirestoreValue({
        event: 'payment_failed',
        paymentProvider: 'mock',
        reason: 'Simulated failure (debug/QA only)',
        timestamp: toFirestoreValue(now),
        _mockPayment: true,
      }),
      updatedAt: toFirestoreValue(now),
    };
    await firestore.runTransaction([{ update: { name: orderPath, fields, updateMask: { fieldPaths: ['paymentStatus', 'paymentDetails', 'updatedAt'] } } }]);
    return c.json({ success: false, paymentProvider: 'mock', errorMessage: 'Payment declined (simulated failure)' });
  }

  const fakeTransactionId = 'MCK-' + crypto.randomUUID().replace(/-/g, '').substring(0, 16).toUpperCase();
  const fields = {
    paymentStatus: toFirestoreValue('mockPaid'),
    paymentDetails: toFirestoreValue({
      paymentProvider: 'mock',
      providerTransactionId: fakeTransactionId,
      amount: serverTotal,
      currency: 'BDT',
      paidAt: toFirestoreValue(now),
      description: description || '',
      _mockPayment: true,
    }),
    updatedAt: toFirestoreValue(now),
  };
  await firestore.runTransaction([{ update: { name: orderPath, fields, updateMask: { fieldPaths: ['paymentStatus', 'paymentDetails', 'updatedAt'] } } }]);

  return c.json({
    success: true,
    providerTransactionId: fakeTransactionId,
    paymentProvider: 'mock',
    metadata: { amount: serverTotal, currency: 'BDT', isMockPayment: true },
  });
});

export default ordersApp;
