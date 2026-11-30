# Security Rules Matrix

| Target | Customer | Seller | Rider | Admin |
| :--- | :--- | :--- | :--- | :--- |
| `users` | Read self, Write self | Read self, Write self | Read self, Write self | Read/Write All |
| `shops` | Read all | Write if `ownerUid == auth.uid` | Read all | Read/Write All |
| `products` | Read all | Write if owner of `shopId` | Read all | Read/Write All |
| `orders` | Read if `customerId == uid` | Read if `shopId == owner` | Read if `riderId == uid` | Read/Write All |
| `categories`| Read all | Read all | Read all | Write All |
| `complaints`| Write new | Write new | Write new | Read/Write All |

*See `firestore.rules` for exact implementation using `hasPermission('...')`.*
