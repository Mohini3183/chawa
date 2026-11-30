import { Hono } from 'hono';
import { FirestoreRestApi, toFirestoreValue, fromFirestoreValue } from './firestore';

type Bindings = {
  FIREBASE_PROJECT_ID?: string;
  FIREBASE_SERVICE_ACCOUNT_CLIENT_EMAIL?: string;
  FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY?: string;
};

const reviewsApp = new Hono<{ Bindings: Bindings }>();

// Helper to verify ID Token (duplicated from orders.ts/index.ts for simplicity)
async function verifyIdToken(token: string, projectId: string): Promise<{ uid: string } | null> {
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

// ─── POST /api/reviews/submit ─────────────────────────────────────────────
reviewsApp.post('/submit', async (c) => {
  const { FIREBASE_PROJECT_ID, FIREBASE_SERVICE_ACCOUNT_CLIENT_EMAIL, FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY } = c.env;
  if (!FIREBASE_PROJECT_ID || !FIREBASE_SERVICE_ACCOUNT_CLIENT_EMAIL || !FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY) {
    return c.json({ error: 'Firebase Admin credentials not configured' }, 503);
  }

  let body: any;
  try {
    body = await c.req.json();
  } catch {
    return c.json({ error: 'Invalid JSON body' }, 400);
  }

  const { idToken, orderId, productId, customerId, shopId, customerSnapshot, rating, comment } = body;
  if (!idToken || !orderId || !productId || !customerId || !shopId || rating == null) {
    return c.json({ error: 'Missing required fields' }, 400);
  }

  const auth = await verifyIdToken(idToken, FIREBASE_PROJECT_ID);
  if (!auth || auth.uid !== customerId) return c.json({ error: 'Unauthorized' }, 401);

  if (rating < 1 || rating > 5) {
    return c.json({ error: 'Rating must be between 1 and 5' }, 400);
  }

  const firestore = await FirestoreRestApi.create(
    FIREBASE_SERVICE_ACCOUNT_CLIENT_EMAIL,
    FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY,
    FIREBASE_PROJECT_ID
  );

  const reviewId = `${orderId}_${productId}`;
  const reviewPath = `projects/${FIREBASE_PROJECT_ID}/databases/(default)/documents/reviews/${reviewId}`;
  const productPath = `projects/${FIREBASE_PROJECT_ID}/databases/(default)/documents/products/${productId}`;
  const shopPath = `projects/${FIREBASE_PROJECT_ID}/databases/(default)/documents/users/${shopId}`;
  const orderPath = `orders/${orderId}`;
  
  // Verify order
  try {
    const doc = await firestore.getDocument(orderPath);
    const orderData = doc.fields;
    if (orderData.customerId?.stringValue !== customerId) {
      return c.json({ error: 'Unauthorized to review this order' }, 403);
    }
    if (orderData.status?.stringValue !== 'completed') {
      return c.json({ error: 'Order must be completed to review' }, 422);
    }
  } catch {
    return c.json({ error: 'Order not found' }, 404);
  }
  
  // Get product to calculate new rating
  let prodAvg = 0, prodCount = 0;
  try {
    const prodDoc = await firestore.getDocument(`products/${productId}`);
    prodAvg = prodDoc.fields.ratingAverage?.doubleValue || prodDoc.fields.ratingAverage?.integerValue || 0;
    prodCount = prodDoc.fields.ratingCount?.integerValue || 0;
  } catch {}

  // Get shop to calculate new rating
  let shopAvg = 0, shopCount = 0;
  try {
    const shopDoc = await firestore.getDocument(`users/${shopId}`);
    shopAvg = shopDoc.fields.ratingAverage?.doubleValue || shopDoc.fields.ratingAverage?.integerValue || 0;
    shopCount = shopDoc.fields.ratingCount?.integerValue || 0;
  } catch {}

  const newProdCount = Number(prodCount) + 1;
  const newProdAvg = ((Number(prodAvg) * Number(prodCount)) + Number(rating)) / newProdCount;

  const newShopCount = Number(shopCount) + 1;
  const newShopAvg = ((Number(shopAvg) * Number(shopCount)) + Number(rating)) / newShopCount;

  const now = new Date();
  
  const writes = [
    {
      update: {
        name: reviewPath,
        fields: {
          orderId: toFirestoreValue(orderId),
          productId: toFirestoreValue(productId),
          customerId: toFirestoreValue(customerId),
          shopId: toFirestoreValue(shopId),
          customerSnapshot: toFirestoreValue(customerSnapshot || {}),
          rating: toFirestoreValue(rating),
          comment: toFirestoreValue(comment || ''),
          status: toFirestoreValue('visible'),
          createdAt: toFirestoreValue(now),
        }
      },
      currentDocument: { exists: false }
    },
    {
      update: {
        name: productPath,
        fields: {
          ratingAverage: toFirestoreValue(newProdAvg),
          ratingCount: toFirestoreValue(newProdCount),
        }
      },
      updateMask: { fieldPaths: ['ratingAverage', 'ratingCount'] }
    },
    {
      update: {
        name: shopPath,
        fields: {
          ratingAverage: toFirestoreValue(newShopAvg),
          ratingCount: toFirestoreValue(newShopCount),
        }
      },
      updateMask: { fieldPaths: ['ratingAverage', 'ratingCount'] }
    }
  ];

  try {
    await firestore.runTransaction(writes);
    return c.json({ success: true, reviewId });
  } catch (e: any) {
    if (e.message?.includes('ALREADY_EXISTS') || e.message?.includes('status: 409')) {
       return c.json({ error: 'You have already submitted a review for this item' }, 409);
    }
    return c.json({ error: 'Failed to submit review', details: e.message }, 500);
  }
});

export default reviewsApp;
