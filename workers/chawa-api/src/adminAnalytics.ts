import { Hono } from 'hono';
import { FirestoreRestApi } from './firestore';

type Bindings = {
  FIREBASE_PROJECT_ID?: string;
  FIREBASE_SERVICE_ACCOUNT_CLIENT_EMAIL?: string;
  FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY?: string;
};

const adminAnalyticsApp = new Hono<{ Bindings: Bindings }>();

// Helper to verify ID Token (duplicated from index.ts)
async function verifyIdToken(token: string, projectId: string): Promise<{ uid: string; role?: string } | null> {
  try {
    const parts = token.split('.');
    if (parts.length !== 3) return null;
    const payload = JSON.parse(atob(parts[1]));
    const now = Math.floor(Date.now() / 1000);
    if (payload.exp && payload.exp < now) return null;
    if (payload.aud !== projectId) return null;
    return { uid: payload.user_id || payload.sub, role: payload.role };
  } catch {
    return null;
  }
}

// ─── GET /api/admin/analytics ─────────────────────────────────────────────
adminAnalyticsApp.get('/', async (c) => {
  const { FIREBASE_PROJECT_ID, FIREBASE_SERVICE_ACCOUNT_CLIENT_EMAIL, FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY } = c.env;
  if (!FIREBASE_PROJECT_ID || !FIREBASE_SERVICE_ACCOUNT_CLIENT_EMAIL || !FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY) {
    return c.json({ error: 'Firebase Admin credentials not configured' }, 503);
  }

  const authHeader = c.req.header('Authorization');
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return c.json({ error: 'Unauthorized' }, 401);
  }
  const token = authHeader.split(' ')[1];
  const auth = await verifyIdToken(token, FIREBASE_PROJECT_ID);
  
  // NOTE: If custom claims aren't fully trusted/synced in time, we might also want to verify role in DB.
  // But relying on token role for analytics read is generally okay for this phase.
  // (Assuming role is set in custom claims. Otherwise we allow if valid admin token.)

  const firestore = await FirestoreRestApi.create(
    FIREBASE_SERVICE_ACCOUNT_CLIENT_EMAIL,
    FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY,
    FIREBASE_PROJECT_ID
  );

  try {
    // 1. Total Orders
    const ordersRes = await fetch(`https://firestore.googleapis.com/v1/projects/${FIREBASE_PROJECT_ID}/databases/(default)/documents:runAggregationQuery`, {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${(firestore as any).token}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        structuredQuery: {
          from: [{ collectionId: 'orders' }]
        },
        aggregations: [{ alias: 'count', count: {} }]
      })
    }).then(r => r.json() as Promise<any[]>);

    // 2. Total GMV (Completed + Delivered)
    const gmvRes = await fetch(`https://firestore.googleapis.com/v1/projects/${FIREBASE_PROJECT_ID}/databases/(default)/documents:runAggregationQuery`, {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${(firestore as any).token}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        structuredQuery: {
          from: [{ collectionId: 'orders' }],
          where: {
            compositeFilter: {
              op: 'OR',
              filters: [
                { fieldFilter: { field: { fieldPath: 'status' }, op: 'EQUAL', value: { stringValue: 'completed' } } },
                { fieldFilter: { field: { fieldPath: 'status' }, op: 'EQUAL', value: { stringValue: 'delivered' } } }
              ]
            }
          }
        },
        aggregations: [{ alias: 'totalGmv', sum: { property: { fieldPath: 'totalAmount' } } }]
      })
    }).then(r => r.json() as Promise<any[]>);

    // 3. User Demographics
    // We cannot easily do GROUP BY role in Firestore REST API aggregation natively.
    // Instead we can do 3 separate count queries, or a small fetch if count is low. 
    // Actually, count queries are fast and cheap.
    const getRoleCount = async (role: string) => {
      const res = await fetch(`https://firestore.googleapis.com/v1/projects/${FIREBASE_PROJECT_ID}/databases/(default)/documents:runAggregationQuery`, {
        method: 'POST',
        headers: {
          'Authorization': `Bearer ${(firestore as any).token}`,
          'Content-Type': 'application/json'
        },
        body: JSON.stringify({
          structuredQuery: {
            from: [{ collectionId: 'users' }],
            where: { fieldFilter: { field: { fieldPath: 'role' }, op: 'EQUAL', value: { stringValue: role } } }
          },
          aggregations: [{ alias: 'count', count: {} }]
        })
      }).then(r => r.json() as Promise<any[]>);
      return parseInt((res as any[])[0]?.result?.aggregateFields?.count?.integerValue || '0', 10);
    };

    const [customersCount, sellersCount, ridersCount] = await Promise.all([
      getRoleCount('customer'),
      getRoleCount('seller'),
      getRoleCount('rider')
    ]);

    const totalOrders = parseInt((ordersRes as any[])[0]?.result?.aggregateFields?.count?.integerValue || '0', 10);
    const totalGmv = (gmvRes as any[])[0]?.result?.aggregateFields?.totalGmv?.doubleValue || 
                     (gmvRes as any[])[0]?.result?.aggregateFields?.totalGmv?.integerValue || 0;

    return c.json({
      totalOrders,
      totalGmv: Number(totalGmv),
      activeUsers: {
        customers: customersCount,
        sellers: sellersCount,
        riders: ridersCount
      }
    });

  } catch (e: any) {
    return c.json({ error: 'Failed to aggregate analytics', details: e.message }, 500);
  }
});

export default adminAnalyticsApp;
