# Setup Free Services

## Pending External Secrets
Chawa is architected to utilize the following services which currently require a free account to be created by the platform owner:

1. **Cloudflare Worker**
   - Location: `workers/chawa-api/`
   - Requirement: `wrangler deploy` to generate a live worker URL.
   - Action: Once deployed, place the URL in `AppConstants.workerBaseUrl`.

2. **Cloudinary**
   - Requirement: Used for high-speed image and video serving.
   - Action: Insert `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET` into the Cloudflare Worker secrets.

3. **Firebase Cloud Messaging (FCM)**
   - Requirement: Required for sending pushes via the worker.
   - Action: Add the Firebase Admin service account to the Cloudflare Worker secrets.

## Payment - Current State
By explicit product decision (Phase 2), Chawa defaults to a **Mock Payment Gateway** (`MockPaymentGatewayService`) when Online Payment is selected.
- The UI mimics a real hosted checkout but simulates latency and success/failure purely in memory.
- All mocked transactions are permanently recorded in Firestore with `paymentProvider: 'mock'` to ensure auditable boundaries.
- **To Swap to Real Gateway**: Implement a new `StripePaymentGatewayService` (or similar) extending `PaymentGatewayService` and swap the Riverpod provider binding.

## Seed Mode (Dev Only)
A "Seed Database (Debug Only)" button is available in the Admin Settings screen to quickly bootstrap an empty project.
It will generate:
- 1 Super Admin (`admin@chawa.app`)
- 1 Verified Seller (`seller@chawa.app`)
- 1 Customer (`customer@chawa.app`)
- 1 Rider (`rider@chawa.app`)
- A rich category tree, catalog products, a dummy video, and sample orders in various transition states.
**NEVER use this button on a production database.**
