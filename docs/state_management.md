# Chawa State Management Architecture

Chawa utilizes **Riverpod** (`flutter_riverpod` v2.x) as its exclusive state management solution. The architecture follows a unidirectional data flow and strict separation of concerns across Data Repositories, Domain Providers, and Presentation Consumers.

---

## 1. Architectural Layers & Provider Types

### 1.1 Repository Layer (`Provider`)
Repositories encapsulate direct interaction with Firebase (Firestore, Auth) and external APIs (Cloudinary). They are exposed as immutable basic providers and injected into domain providers.
```dart
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
  );
});
```

### 1.2 Async Domain Layer (`FutureProvider` & `StreamProvider`)
Read-only queries, lists, and real-time streams use asynchronous providers with automatic disposal (`autoDispose`) to release memory when screens are navigated away from.
- **Real-time Streams**: Used for high-frequency updates such as active order tracking, unread notification badges, and chat threads.
- **Future Queries**: Used for one-off reads like product details, shop profiles, and analytics reports.

```dart
final riderActiveOrderProvider = FutureProvider.autoDispose<OrderModel?>((ref) async {
  final user = ref.watch(authRepositoryProvider).currentUser;
  if (user == null) return null;
  return ref.watch(riderRepositoryProvider).getRiderActiveOrder(user.uid).then((res) => res.value);
});
```

### 1.3 Mutable State & Complex Actions (`NotifierProvider`)
Interactive features requiring state mutation, validation rules, and offline persistence (such as Shopping Cart, Checkout, and Form Builders) use `Notifier` or `AsyncNotifier`.
```dart
final cartProvider = NotifierProvider<CartNotifier, CartModel>(() {
  return CartNotifier();
});
```

---

## 2. Key State Lifecycles & Rules

### 2.1 The Single-Shop Cart Rule
To prevent fulfillment conflicts, a shopping cart can only hold items from a single shop at any given time.
- **Enforcement in `CartNotifier`**: When `addItem()` is invoked for a product belonging to a different `shopId` than the existing cart items, an exception (`DIFFERENT_SHOP`) is thrown.
- **UI Resolution**: The UI catches this exception and prompts the user with a dialog: *"Your cart contains items from another shop. Would you like to clear the cart and add this item?"*

### 2.2 Shell Navigation & Tab State Preservation
Chawa employs **GoRouter** with role-specific `ShellRoute` wrappers (`CustomerShell`, `SellerShell`, `RiderShell`, `AdminShell`).
- Each shell maintains independent navigation state across its tabs (e.g., Home, Search, Video, Cart, Profile).
- Using `extendBody: true` combined with Riverpod's `ref.watch(cartProvider)` allows cross-cutting overlays (like the persistent Cart Strip in `CustomerShell`) to react instantaneously to state mutations regardless of which tab is active.

### 2.3 Cache Invalidation & Refresh
To avoid stale UI data without relying on continuous Firestore streaming (which increases reads and drains battery), screens implement pull-to-refresh connected directly to provider invalidation:
```dart
RefreshIndicator(
  onRefresh: () async {
    ref.invalidate(homeCategoriesProvider);
    ref.invalidate(homeProductsProvider);
  },
  child: CustomScrollView(...),
)
```
