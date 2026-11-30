# Requirements Traceability Matrix

This matrix maps every screen to its underlying data layer and security rules to ensure 100% coverage and no dead ends.

| Screen / Widget | Route / Constant | Provider / Controller | Repository / Collection | Permission Rule | Acceptance Test |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Customer** |
| Home Screen | `RouteNames.customerHome` | `homeControllerProvider` | `ProductRepository` / `products` | Public read | |
| Search Results | `RouteNames.customerSearchResults` | `searchControllerProvider` | `ProductRepository` / `products` | Public read | |
| Product Details | `RouteNames.customerProductDetails` | `productDetailsProvider` | `ProductRepository` / `products` | Public read | |
| Cart | `RouteNames.customerCart` | `cartProvider` | Local / `users/{uid}` | User only | |
| Checkout | `RouteNames.customerCheckout` | `checkoutControllerProvider` | `OrderRepository` / `orders` | User only | |
| Payment | `RouteNames.customerPayment` | `PaymentGatewayService` | `OrderRepository` / `orders` | User only | |
| Order History | `RouteNames.customerOrderHistory` | `customerOrdersProvider` | `OrderRepository` / `orders` | User only | |
| Order Tracking | `RouteNames.customerOrderTracking` | `orderTrackingProvider` | `OrderRepository` / `orders` | User only | |
| Profile | `RouteNames.customerProfile` | `userProfileProvider` | `AuthRepository` / `users` | User only | |
| Wishlist | `RouteNames.customerWishlist` | `wishlistProvider` | `ProductRepository` / `products` | User only | |
| Notifications | `RouteNames.customerNotifications` | `notificationsProvider` | `NotificationRepo` / `notifications`| User only | |
| Video Feed | `RouteNames.customerVideoFeed` | `videoFeedProvider` | `VideoRepository` / `videos` | Public read | |
| **Seller** |
| Dashboard | `RouteNames.sellerDashboard` | `sellerDashboardProvider` | Multiple Repositories | Seller only | |
| Inventory (S11)| `RouteNames.sellerInventory` | `sellerInventoryProvider` | `ProductRepository` / `products` | Seller owner | |
| Add/Edit Product| `RouteNames.sellerAddEditProduct` | `productFormController` | `ProductRepository` / `products` | Seller owner | |
| Orders | `RouteNames.sellerOrders` | `sellerOrdersProvider` | `OrderRepository` / `orders` | Seller owner | |
| Analytics | `RouteNames.sellerAnalytics` | `sellerAnalyticsProvider` | `OrderRepository` / `orders` | Seller owner | |
| Promotions | `RouteNames.sellerPromotions` | `sellerPromotionsProvider` | `PromotionRepository`/`promotions`| Public read | |
| Video Upload | `RouteNames.sellerUploadVideo` | `videoUploadController` | `VideoRepository` / `videos` | Seller owner | |
| **Rider** |
| Dashboard | `RouteNames.riderDashboard` | `riderDashboardProvider` | Multiple Repositories | Rider only | |
| Available Orders| `RouteNames.riderAvailableOrders`| `availableOrdersProvider` | `OrderRepository` / `orders` | Rider only | |
| Active Delivery | `RouteNames.riderActiveDelivery` | `activeDeliveryProvider` | `OrderRepository` / `orders` | Rider assignee| |
| Earnings | `RouteNames.riderEarnings` | `riderEarningsProvider` | `OrderRepository` / `orders` | Rider assignee| |
| **Admin** |
| Dashboard | `RouteNames.adminDashboard` | `adminDashboardProvider` | Multiple Repositories | Admin only | |
| Users | `RouteNames.adminUsers` | `adminUsersProvider` | `UserRepository` / `users` | Admin only | |
| Sellers | `RouteNames.adminSellers` | `adminSellersProvider` | `UserRepository` / `users` | Admin only | |
| Riders | `RouteNames.adminRiders` | `adminRidersProvider` | `UserRepository` / `users` | Admin only | |
| Verifications | `RouteNames.adminVerifications` | `adminVerificationsProvider`| `UserRepository` / `users` | Admin only | |
| Orders | `RouteNames.adminOrders` | `adminOrdersProvider` | `OrderRepository` / `orders` | Admin only | |
| Products | `RouteNames.adminProducts` | `adminProductsProvider` | `ProductRepository` / `products` | Admin only | |
| Categories | `RouteNames.adminCategories` | `adminCategoriesProvider` | `CategoryRepository` / `categories`| Admin only | |
| Promotions | `RouteNames.adminPromotions` | `adminPromotionsProvider` | `PromotionRepository`/`promotions`| Admin only | |
| Help Desk | `RouteNames.adminComplaints` | `adminComplaintsProvider` | `ComplaintRepository`/`complaints`| Admin only | |
| Analytics (A13) | `RouteNames.adminAnalytics` | `platformStatsProvider` | Multiple Repositories | Admin only | |
| Settings | `RouteNames.adminSettings` | `adminSettingsProvider` | Multiple Repositories | Super Admin | |

*Note: This is a living document, updated dynamically as routes are wired and audited.*
