# Firestore Schema

| Collection | Description | Key Fields | Subcollections |
| :--- | :--- | :--- | :--- |
| `users` | All authentication profiles (customer, seller, rider, admin). | `role`, `status`, `displayName` | `notifications`, `deviceTokens` |
| `shops` | Seller entity configuration and stats. | `ownerUid`, `verificationStatus` | `promotions` |
| `products` | E-commerce items. | `shopId`, `price`, `stockCount` | |
| `orders` | Transaction state. | `status`, `shopId`, `customerId`, `riderId`| |
| `categories` | Platform category tree. | `name`, `parentCategoryId` | |
| `complaints` | Unified disputes/tickets/reports. | `sourceType`, `status`, `targetId` | |
| `promotions` | Global campaigns & banners. | `targetRole`, `status`, `metadata` | |
| `videos` | Shoppable TikTok-style feed items. | `shopId`, `url`, `linkedProducts` | |
