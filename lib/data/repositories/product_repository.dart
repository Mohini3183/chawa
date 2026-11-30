import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/firestore_paths.dart';
import '../../core/services/supabase_storage_service.dart';
import '../../core/utils/result.dart';
import '../../core/utils/search_token_utils.dart';
import '../../core/utils/paginated_data.dart';
import '../models/product_model.dart';
import '../models/enums/shop_status.dart';

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepository(firestore: FirebaseFirestore.instance);
});

class ProductRepository {
  final FirebaseFirestore _firestore;

  ProductRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  Future<Result<PaginatedData<ProductModel>>> getPopularProducts({
    int limit = 10,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      var query = _firestore
          .collection(FirestorePaths.products)
          .where('status', isEqualTo: 'active')
          .where('isPublic', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();

      final products = snapshot.docs
          .map((doc) => ProductModel.fromMap(doc.data(), docId: doc.id))
          .toList();

      if (products.isEmpty && startAfter == null) {
        return Result.success(PaginatedData(data: [], hasMore: false));
      }

      final lastDoc = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
      final hasMore = snapshot.docs.length == limit;

      return Result.success(
        PaginatedData(data: products, lastDoc: lastDoc, hasMore: hasMore),
      );
    } catch (e) {
      return Result.failure('Failed to load products: $e');
    }
  }

  Future<Result<ProductModel>> getProduct(String productId) async {
    try {
      final doc = await _firestore
          .collection(FirestorePaths.products)
          .doc(productId)
          .get();
      if (!doc.exists) {
        return Result.failure('Product not found');
      }

      return Result.success(ProductModel.fromMap(doc.data()!, docId: doc.id));
    } catch (e) {
      return Result.failure('Failed to get product: $e');
    }
  }

  /// Get all products for a specific shop
  Future<Result<PaginatedData<ProductModel>>> getShopProducts(
    String shopId, {
    int limit = 20,
    DocumentSnapshot? startAfter,
    bool publicOnly = false,
  }) async {
    try {
      final snapshot = await _firestore
          .collection(FirestorePaths.products)
          .where('sellerUid', isEqualTo: shopId)
          .get();

      var products = snapshot.docs
          .map((doc) => ProductModel.fromMap(doc.data(), docId: doc.id))
          .toList();

      if (publicOnly) {
        products = products
            .where((p) => p.status == ProductStatus.active && p.isPublic)
            .toList();
      }

      products.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      if (products.isEmpty && startAfter == null) {
        return Result.success(PaginatedData(data: [], hasMore: false));
      }

      final limited = products.take(limit).toList();
      final lastDoc = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
      final hasMore = products.length > limit;

      return Result.success(
        PaginatedData(data: limited, lastDoc: lastDoc, hasMore: hasMore),
      );
    } catch (e) {
      return Result.failure('Failed to load shop products: $e');
    }
  }

  /// Stream all products for a specific shop
  Stream<List<ProductModel>> streamShopProducts(String shopId) {
    return _firestore
        .collection(FirestorePaths.products)
        .where('shopId', isEqualTo: shopId)
        .where('sellerUid', isEqualTo: shopId) // MVP canonical owner constraint
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => ProductModel.fromMap(doc.data(), docId: doc.id))
                  .toList()
                ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        );
  }

  /// Create a new product
  Future<Result<String>> createProduct(ProductModel product) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return Result.failure('User not authenticated');

      try {
        final shopSnap = await _firestore.collection(FirestorePaths.shops).doc(product.shopId).get();
        if (shopSnap.exists && (shopSnap.data()?['status'] == 'suspended' || shopSnap.data()?['status'] == 'rejected')) {
          return Result.failure('Shop is suspended or rejected');
        }
      } catch (shopErr) {
        debugPrint('Shop status precheck note: $shopErr');
      }

      final ref = _firestore.collection(FirestorePaths.products).doc();
      final newProduct = ProductModel(
        id: ref.id,
        shopId: uid,
        name: product.name,
        nameLower: SearchTokenUtils.generateNameLower(product.name),
        description: product.description,
        price: product.price,
        discountType: product.discountType ??
            ((product.discountValue != null && product.discountValue! > 0)
                ? 'fixed'
                : null),
        discountValue: product.discountValue,
        finalPrice: product.finalPrice,
        stockQuantity: product.stockQuantity,
        imageAssetIds: product.imageAssetIds,
        primaryImageUrl: product.imageAssetIds.isNotEmpty
            ? product.imageAssetIds.first
            : null,
        categoryId: product.categoryId,
        searchTokens: SearchTokenUtils.generateTokens(product.name),
        sellerUid: uid,
        isPublic: false,
        status: ProductStatus.draft,
        ratingAverage: 0.0,
        ratingCount: 0,
        salesCount: 0,
        createdAt: product.createdAt,
        updatedAt: product.updatedAt,
      );

      await ref.set(newProduct.toMap());
      return Result.success(ref.id);
    } catch (e) {
      return Result.failure('Failed to create product: $e');
    }
  }

  /// Update an existing product
  Future<Result<void>> updateProduct(
    String productId,
    Map<String, dynamic> data,
  ) async {
    try {
      data['updatedAt'] = FieldValue.serverTimestamp();

      // Keep primary image in sync if imageAssetIds are updated
      if (data.containsKey('imageAssetIds')) {
        final images = data['imageAssetIds'] as List<dynamic>?;
        data['primaryImageUrl'] = (images != null && images.isNotEmpty)
            ? images.first
            : null;
      }

      // Update search tokens if name is updated
      if (data.containsKey('name')) {
        final newName = data['name'] as String;
        data['nameLower'] = SearchTokenUtils.generateNameLower(newName);
        data['searchTokens'] = SearchTokenUtils.generateTokens(newName);
      }

      await _firestore
          .collection(FirestorePaths.products)
          .doc(productId)
          .update(data);
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to update product: $e');
    }
  }

  /// Explicit publish action with validation
  Future<Result<void>> publishProduct(String productId) async {
    try {
      final doc = await _firestore
          .collection(FirestorePaths.products)
          .doc(productId)
          .get();
      if (!doc.exists) return Result.failure('Product not found');
      final data = doc.data()!;

      if (data['name'] == null || data['name'].toString().isEmpty) {
        return Result.failure('Title required');
      }
      if (data['categoryId'] == null || data['categoryId'].toString().isEmpty) {
        return Result.failure('Category required');
      }
      if ((data['price'] ?? 0) <= 0) {
        return Result.failure('Price must be greater than 0');
      }
      if ((data['stockQuantity'] ?? 0) < 0) {
        return Result.failure('Stock cannot be negative');
      }

      final images = data['imageAssetIds'] as List<dynamic>?;
      if (images == null || images.isEmpty) {
        return Result.failure('At least one image is required');
      }

      final shopRef = _firestore
          .collection(FirestorePaths.shops)
          .doc(data['shopId']);
      final shopSnap = await shopRef.get();
      if (!shopSnap.exists) {
        return Result.failure('Shop not found. Please complete shop verification first.');
      } else if (shopSnap.data()?['status'] == 'suspended' || shopSnap.data()?['status'] == 'rejected') {
        return Result.failure('Shop is suspended or rejected');
      } else if (shopSnap.data()?['status'] != 'active') {
        return Result.failure('Shop is not active. Your shop verification must be approved before publishing products.');
      }

      final prodRef = _firestore.collection(FirestorePaths.products).doc(productId);
      
      await _firestore.runTransaction((transaction) async {
        final snap = await transaction.get(prodRef);
        if (!snap.exists) throw Exception('Product not found');
        
        transaction.update(prodRef, {
          'status': ProductStatus.active.name,
          'isPublic': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      // Verify final state
      final verifySnap = await prodRef.get();
      if (!verifySnap.exists || verifySnap.data()?['status'] != 'active' || verifySnap.data()?['isPublic'] != true) {
        return Result.failure('Posting failed verification');
      }

      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to post product: $e');
    }
  }

  /// Soft delete a product by setting status to archived
  Future<Result<void>> deleteProduct(String productId) async {
    try {
      // In this system, we use ProductStatus enum instead of strings.
      // But we can just use the update method.
      await _firestore
          .collection(FirestorePaths.products)
          .doc(productId)
          .update({
            'status': ProductStatus.removed.name,
            'isPublic': false,
            'updatedAt': FieldValue.serverTimestamp(),
          });
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to delete product: $e');
    }
  }

  /// Permanently delete a product and remove its image/video assets from Supabase Storage
  Future<Result<void>> hardDeleteProduct(String productId) async {
    try {
      final doc = await _firestore
          .collection(FirestorePaths.products)
          .doc(productId)
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        final images = data['imageAssetIds'] as List<dynamic>? ?? [];
        final videoUrl = data['videoUrl'] as String?;

        // Delete images from Supabase Storage
        for (final img in images) {
          if (img is String && img.isNotEmpty) {
            await SupabaseStorageService.deleteFromUrl(img);
          }
        }

        // Delete attached video from Supabase Storage if present
        if (videoUrl != null && videoUrl.isNotEmpty) {
          await SupabaseStorageService.deleteFromUrl(videoUrl);
        }

        // Delete document from Firestore
        await _firestore
            .collection(FirestorePaths.products)
            .doc(productId)
            .delete();
      }

      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to permanently delete product: $e');
    }
  }

  /// Submit a user report for a product to the moderation queue
  Future<Result<void>> reportProduct({
    required String userId,
    required String productId,
    required String reason,
  }) async {
    try {
      await _firestore.collection('reports').add({
        'reporterId': userId,
        'targetId': productId,
        'targetType': 'product',
        'reason': reason,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to report product: $e');
    }
  }
}
