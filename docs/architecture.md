# Architecture

## Core Patterns
- **Riverpod**: Global dependency injection and state management.
- **GoRouter**: For all routing and deep linking.
- **Repository Pattern**: Strict data abstraction behind Repositories (`AuthRepository`, `OrderRepository`, etc).

## Important Architectural Deviations
### Rider Assignment Concurrency
Per Section 7.3 of the original spec, rider assignment was intended to be mediated via a separate `deliveryRequests/{orderId}` collection to prevent race conditions.
**Deviation**: To simplify state overhead, `order_repository.dart`'s `assignRiderToOrder` locks both the rider document and the order document directly inside a Firestore transaction. It verifies rider eligibility and rejects if the order is already assigned. This natively achieves the exact concurrency safety required by the specification with less architectural complexity.

## Cloud Services Integration
- **Firebase Firestore**: Main database.
- **Firebase Auth**: Authentication for all three roles.
- **Firebase Cloud Messaging (FCM)**: Client-side push notification registry.
- **Cloudflare Workers (`workers/chawa-api`)**: Edge functions for Cloudinary signature generation and media deletion.
- **Cloudinary**: Fast media delivery for products and videos.
