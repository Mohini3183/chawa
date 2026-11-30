# Chawa Testing Strategy & Validation Guide

This document outlines the testing methodologies, quality assurance standards, and verification checklists for the Chawa mobile application, ensuring production-grade reliability across all 4 role architectures.

---

## 1. Static Analysis & Linting
Chawa enforces strict Dart static analysis to catch potential runtime errors, type mismatches, and deprecated member usages before code reaches production.
- **Command**: `flutter analyze`
- **Target**: **0 errors**, **0 warnings**.
- **Rules Emphasized**:
  - No unused imports or dead code.
  - No `print()` calls in production code (use structured logging or debug prints).
  - Modern Flutter APIs (`withValues()` over deprecated `withOpacity()`, `activeThumbColor` over `activeColor`).

---

## 2. Testing Pyramid & Automation

### 2.1 Unit Tests (Models & Utilities)
Unit tests validate core business logic, serialization (`toMap`/`fromMap`), and cryptographic/formatting utilities in isolation.
- **Key Targets**:
  - `CartModel` and `CartItemModel`: Validate subtotal calculations, item counts, and single-shop rule enforcement.
  - `PhoneUtils` and `HashUtils`: Verify Bangladeshi phone number normalization (`+880` format) and SHA-256 hashing.
  - `Result<T>` monad: Verify success/failure propagation without throwing unhandled exceptions.

### 2.2 Provider & State Tests (Riverpod)
Using Riverpod's `ProviderContainer`, state tests verify asynchronous transitions and notifier mutations without rendering UI widgets.
- **Key Targets**:
  - `CartNotifier`: Test adding items, quantity updates, stock overflow errors, and cart clearing.
  - `OrderRepository` query methods: Verify correct Firestore filtering for role-specific views (`getSellerNewOrders`, `getAvailableOrders`).

### 2.3 Widget & Integration Tests
Widget tests verify UI rendering, accessibility labels, and user interaction flows using mock providers.
- **Key Targets**:
  - Role Shells (`CustomerShell`, `SellerShell`, `RiderShell`): Verify bottom navigation routing and badge visibility.
  - Checkout & Active Delivery Screens: Verify button state toggles during asynchronous submission.

---

## 3. Manual Verification & User Acceptance Checklist

When deploying to testing devices or Android/iOS emulators, verify the following role-based workflows:

### 3.1 Customer Lifecycle
- [ ] Register new customer account via phone verification / login.
- [ ] Browse home screen category carousel, video feed, and product grid.
- [ ] Add item to cart; verify persistent cart strip appears in `CustomerShell`.
- [ ] Attempt adding item from a different shop; verify single-shop conflict modal appears.
- [ ] Proceed to checkout, select COD, and place order.
- [ ] Open Settings (`C26`); test Bangla/English language switch and clear cache dialog.
- [ ] Open Help & Support (`C25`); test expanding FAQs and dispute initiation modal.

### 3.2 Seller Lifecycle
- [ ] Register new shop (`S2`) with NID and physical address fields.
- [ ] View live Firestore statistics on Seller Dashboard (`S5`).
- [ ] Add a new product (`S9`) with price, stock, and category selection.
- [ ] Open Orders tab (`S14/S16`); accept new order, mark as packed, and mark ready for pickup.

### 3.3 Rider Lifecycle
- [ ] Toggle Online/Offline switch on Rider Dashboard (`R2`).
- [ ] Browse Available Orders queue (`R3`); select an order to view Delivery Details (`R4`).
- [ ] Accept delivery; verify transition to Active Delivery Screen (`C35/R5/R6/R7`).
- [ ] For COD orders, verify cash collection confirmation checkbox is required before marking delivered.
- [ ] Check Rider Earnings (`R10`) for updated daily and total earnings.
