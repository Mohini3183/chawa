# Screen Checklist (Final Acceptance)

## Phase 1 & 2 Screens Complete
- [x] All routes mapped one-to-one in `requirements_traceability.md`.
- [x] C16 Payment Screen simulated hosted gateway.
- [x] S11 Seller Inventory Screen.
- [x] A13 Admin Analytics Screen.
- [x] Admin Help Desk merged into ComplaintRepository (Reports/Tickets/Disputes).
- [x] Admin & Seller Promotions merged into PromotionRepository.
- [x] Notifications stream genuine FCM data without silent fabricated fallbacks.

## Hard Rules
- [x] Every `RouteNames` constant has exactly one registered route.
- [x] Every registered route has at least one caller (deep link or navigation).
- [x] `paymentProvider: 'mock'` enforces auditability for fake payments.
- [x] `workers/chawa-api/` is deploy-ready.
- [x] Real unit tests validate high-risk business logic (transitions, concurrency).
