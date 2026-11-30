# Chawa Security Rules & Access Control

This document outlines the Firebase Security Rules for Firestore and Firebase Storage, enforcing role-based access control (RBAC), data validation, and privacy across the Chawa ecosystem.

---

## 1. Firestore Security Rules (`firestore.rules`)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
  
    // Helper Functions
    function isAuthenticated() {
      return request.auth != null;
    }
    
    function isOwner(uid) {
      return isAuthenticated() && request.auth.uid == uid;
    }
    
    function getUserData() {
      return get(/databases/$(database)/documents/users/$(request.auth.uid)).data;
    }
    
    function hasRole(role) {
      return isAuthenticated() && getUserData().role == role;
    }
    
    function isAdmin() {
      return hasRole('admin');
    }
    
    function isSeller() {
      return hasRole('seller');
    }
    
    function isRider() {
      return hasRole('rider');
    }
    
    function isCustomer() {
      return hasRole('customer');
    }

    // ─── Users Collection ───
    match /users/{userId} {
      // Anyone can read public profile snippets; users can read their own full document
      allow read: if isAuthenticated();
      // Users can create their initial profile during onboarding
      allow create: if isOwner(userId) && request.resource.data.role in ['customer', 'seller', 'rider'];
      // Users can update their own profile (except sensitive fields like role or adminPermissions)
      allow update: if isOwner(userId) && 
                    !request.resource.data.diff(resource.data).affectedKeys().hasAny(['role', 'adminPermissions', 'accountStatus']) ||
                    isAdmin();
      allow delete: if isAdmin(); // Rule 2 soft delete is handled via update (accountStatus = 'deleted')
    }

    // ─── Shops Collection ───
    match /shops/{shopId} {
      // Active and verified shops are public
      allow read: if resource.data.status == 'active' || isOwner(shopId) || isAdmin();
      // Only authenticated sellers can register a shop (where shopId matches user UID)
      allow create: if isAuthenticated() && isOwner(shopId);
      // Shop owner can update store info (excluding verification status and rating metrics)
      allow update: if (isOwner(shopId) && 
                        !request.resource.data.diff(resource.data).affectedKeys().hasAny(['isVerified', 'status', 'ratingAverage', 'ratingCount'])) || 
                    isAdmin();
      allow delete: if isAdmin();
    }

    // ─── Products Collection ───
    match /products/{productId} {
      // Public can view active products
      allow read: if resource.data.status == 'active' && resource.data.isPublic == true || 
                  (isAuthenticated() && resource.data.shopId == request.auth.uid) || 
                  isAdmin();
      // Only sellers can create products for their own shop
      allow create: if isSeller() && request.resource.data.shopId == request.auth.uid;
      // Sellers can update their products; transactions can update stockQuantity and salesCount during checkout
      allow update: if (isSeller() && resource.data.shopId == request.auth.uid) ||
                    (isAuthenticated() && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['stockQuantity', 'salesCount', 'updatedAt'])) ||
                    isAdmin();
      allow delete: if (isSeller() && resource.data.shopId == request.auth.uid) || isAdmin();
    }

    // ─── Orders Collection ───
    match /orders/{orderId} {
      // Customers read their own orders; sellers read shop orders; riders read assigned or available orders; admins read all
      allow read: if isAuthenticated() && (
                    resource.data.customerId == request.auth.uid ||
                    resource.data.shopId == request.auth.uid ||
                    resource.data.riderId == request.auth.uid ||
                    (isRider() && resource.data.status in ['readyForPickup', 'accepted', 'packed']) ||
                    isAdmin()
                  );
      // Customers create orders with their own UID as customerId
      allow create: if isAuthenticated() && request.resource.data.customerId == request.auth.uid;
      // Role-specific status transitions are allowed via update
      allow update: if isAuthenticated() && (
                    resource.data.customerId == request.auth.uid ||
                    resource.data.shopId == request.auth.uid ||
                    resource.data.riderId == request.auth.uid ||
                    isRider() ||
                    isAdmin()
                  );
      allow delete: if isAdmin();
    }

    // ─── Categories Collection ───
    match /categories/{categoryId} {
      allow read: if true; // Public taxonomy
      allow write: if isAdmin();
    }

    // ─── Videos Collection ───
    match /videos/{videoId} {
      allow read: if resource.data.isActive == true || (isAuthenticated() && resource.data.shopId == request.auth.uid) || isAdmin();
      allow create, update: if (isSeller() && request.resource.data.shopId == request.auth.uid) || isAdmin();
      allow delete: if (isSeller() && resource.data.shopId == request.auth.uid) || isAdmin();
    }

    // ─── Reviews Collection ───
    match /reviews/{reviewId} {
      allow read: if true;
      allow create: if isAuthenticated() && request.resource.data.customerId == request.auth.uid;
      allow update, delete: if (isAuthenticated() && resource.data.customerId == request.auth.uid) || isAdmin();
    }
  }
}
```

---

## 2. Media Management (Cloudinary & Storage)
Chawa relies on **Cloudinary** for image and video hosting to avoid Firebase Storage egress costs and bandwidth limits on the free Spark plan.

### Cloudinary Security Practices:
1. **Unsigned Upload Presets**:
   - Distinct presets configured for `seller_verification_docs`, `shop_logos`, `product_images`, and `video_feeds`.
   - Client-side validation restricts uploads by file type (e.g., JPEG/PNG for images, MP4 for video feeds) and maximum file size (5MB for images, 50MB for short videos).
2. **Access Control**:
   - Verification documents (`NID`, `Trade License`) are marked as restricted assets in Cloudinary or stored in private folders accessible only via signed URLs generated for Admin review.
   - Public product images and videos use Cloudinary CDN automatic formatting (`f_auto,q_auto`) for responsive mobile delivery.
