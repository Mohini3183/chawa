import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../constants/firestore_paths.dart';
import '../../data/mock/mock_catalog.dart';
import '../../data/repositories/category_repository.dart';
import '../../core/utils/result.dart';

class SeedService {
  SeedService._();
  static final SeedService instance = SeedService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<Result<void>> seedDatabase() async {
    const bool isMockSeedEnabled = bool.fromEnvironment('ENABLE_MOCK_SEED', defaultValue: false);
    
    if (!kDebugMode || !isMockSeedEnabled) {
      debugPrint('Seed blocked: only allowed in debug mode with ENABLE_MOCK_SEED=true');
      return Result.failure('Seed blocked: production safety active');
    }

    try {
      debugPrint('Starting database seed...');

      // 1. Seed Users (Admin, Seller, Customer, Rider)
      final users = [
        {
          'uid': 'admin_user',
          'authEmail': 'admin@chawa.app',
          'role': 'admin',
          'accountStatus': 'active',
          'fullName': 'Super Admin',
          'phoneNormalized': '+8801700000000',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        {
          'uid': 'owner_mock_1',
          'authEmail': 'seller@chawa.app',
          'role': 'seller',
          'accountStatus': 'active',
          'fullName': 'Verified Seller',
          'phoneNormalized': '+8801700000001',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        {
          'uid': 'customer_user',
          'authEmail': 'customer@chawa.app',
          'role': 'customer',
          'accountStatus': 'active',
          'fullName': 'Valued Customer',
          'phoneNormalized': '+8801700000002',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        {
          'uid': 'rider_user',
          'authEmail': 'rider@chawa.app',
          'role': 'rider',
          'accountStatus': 'active',
          'fullName': 'Fast Rider',
          'phoneNormalized': '+8801700000003',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
      ];

      for (var user in users) {
        await _firestore
            .collection(FirestorePaths.users)
            .doc(user['uid'] as String)
            .set(user);
      }
      debugPrint('Seeded ${users.length} users');

      // 1.5 Seed Curated Categories
      final categoryRepo = CategoryRepository(firestore: _firestore);
      await categoryRepo.deployDefaultCategories();
      debugPrint('Seeded curated categories');

      // 2. Seed Shops & Products
      final shops = MockCatalog.getShops();
      for (var shop in shops) {
        await _firestore
            .collection(FirestorePaths.shops)
            .doc(shop.id)
            .set(shop.toMap());
      }

      final products = MockCatalog.getProducts();
      for (var prod in products) {
        await _firestore
            .collection(FirestorePaths.products)
            .doc(prod.id)
            .set(prod.toMap());
      }
      debugPrint('Seeded shops and products');

      // 3. Seed Video
      final video = {
        'id': 'video_mock_1',
        'shopId': 'shop_mock_1',
        'sellerUid': 'owner_mock_1',
        'productId': products.first.id,
        'videoUrl':
            'https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4',
        'thumbnailUrl':
            'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?w=500',
        'caption': 'Check out our latest electronics drop! #tech #gadgets',
        'status': 'approved',
        'visibility': 'public',
        'likesCount': 0,
        'viewsCount': 0,
        'savesCount': 0,
        'sharesCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
      };
      await _firestore
          .collection(FirestorePaths.videos)
          .doc(video['id'] as String)
          .set(video);
      debugPrint('Seeded 1 video');

      // 4. Seed Canonical Orders for Live Presentation (placed, accepted, readyForPickup, outForDelivery, delivered)
      final canonicalStatuses = [
        'placed',
        'accepted',
        'readyForPickup',
        'outForDelivery',
        'delivered',
      ];
      for (int i = 0; i < canonicalStatuses.length; i++) {
        final orderId = 'order_mock_$i';
        final status = canonicalStatuses[i];
        final isDelivered = status == 'delivered';
        final hasRider = status == 'outForDelivery' || isDelivered;

        final order = {
          'id': orderId,
          'customerId': 'customer_user',
          'shopId': 'shop_mock_1',
          'sellerId': 'owner_mock_1',
          'riderId': hasRider ? 'rider_user' : null,
          'status': status,
          'stockRestored': false,
          'items': [
            {
              'productId': products.first.id,
              'name': products.first.name,
              'price': products.first.price,
              'finalPrice': products.first.price,
              'quantity': 1,
              'condition': 'New',
            },
          ],
          'shopSnapshot': {
            'name': shops.first.name,
            'ownerUid': 'owner_mock_1',
            'phone': '+8801700000001',
          },
          'customerSnapshot': {
            'name': 'Valued Customer',
            'phone': '+8801700000002',
          },
          'deliveryAddress': {
            'street': 'Road 11, House 42',
            'area': 'Gulshan',
            'city': 'Dhaka',
            'phone': '+8801700000002',
          },
          'subtotal': 1500.0 + (i * 100),
          'deliveryFee': 60.0,
          'discount': 0.0,
          'totalAmount': 1560.0 + (i * 100),
          'commissionRate': 0.10,
          'commissionAmount': (1500.0 + (i * 100)) * 0.10,
          'sellerNet': (1500.0 + (i * 100)) * 0.90,
          'riderEarning': 45.0,
          'paymentMethod': 'cod',
          'paymentStatus': isDelivered ? 'paid' : 'unpaid',
          'statusTimestamps': {
            'placed': FieldValue.serverTimestamp(),
            if (status != 'placed') status: FieldValue.serverTimestamp(),
          },
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        };
        await _firestore
            .collection(FirestorePaths.orders)
            .doc(orderId)
            .set(order);

        // Seed delivery request for ready/delivery states
        if (status == 'readyForPickup' || hasRider) {
          final deliveryReq = {
            'orderId': orderId,
            'sellerId': 'owner_mock_1',
            'shopId': 'shop_mock_1',
            'riderId': hasRider ? 'rider_user' : null,
            'status': status == 'readyForPickup'
                ? 'open'
                : (isDelivered ? 'delivered' : 'assigned'),
            'pickupAddress': {'area': 'Gulshan', 'city': 'Dhaka'},
            'deliveryAddress': {'area': 'Gulshan', 'city': 'Dhaka'},
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          };
          await _firestore
              .collection(FirestorePaths.deliveryRequests)
              .doc(orderId)
              .set(deliveryReq);
        }
      }
      debugPrint('Seeded ${canonicalStatuses.length} canonical orders & delivery requests');

      debugPrint('Database seed completed successfully!');
      return Result.success(null);
    } catch (e) {
      debugPrint('Error during database seed: $e');
      return Result.failure(e.toString());
    }
  }
}
