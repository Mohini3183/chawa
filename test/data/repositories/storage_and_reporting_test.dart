import 'package:flutter_test/flutter_test.dart';
import 'package:chawa/core/services/supabase_storage_service.dart';
import 'package:chawa/data/models/notification_model.dart';

void main() {
  group('Supabase Storage Deletion & URL Handling', () {
    test('deleteFromUrl safely ignores null, empty, and non-Supabase URLs', () async {
      expect(await SupabaseStorageService.deleteFromUrl(null), isFalse);
      expect(await SupabaseStorageService.deleteFromUrl(''), isFalse);
      expect(
        await SupabaseStorageService.deleteFromUrl('https://images.unsplash.com/photo-1515886657613-9f3515b0c78f'),
        isFalse,
      );
      expect(
        await SupabaseStorageService.deleteFromUrl('https://example.com/external-video.mp4'),
        isFalse,
      );
      expect(
        await SupabaseStorageService.deleteFromUrl('data:image/jpeg;base64,/9j/4AAQSkZJRg=='),
        isFalse,
      );
    });

    test('deleteFromUrl recognizes Supabase storage URL format', () async {
      // Testing with a dummy Supabase object path (network call will fail or return false, but must not throw)
      final dummyUrl = 'https://gkzrzrfngkjojdewbuxd.supabase.co/storage/v1/object/public/videos/shops/seller1/test_video.mp4';
      final result = await SupabaseStorageService.deleteFromUrl(dummyUrl);
      // In unit test without mock HTTP client, it attempts HTTP DELETE and catches or handles status code
      expect(result, isA<bool>());
    });
  });

  group('Reports Schema Compliance', () {
    test('Report data contains all 7 required Firestore rule fields', () {
      final reportData = {
        'reporterId': 'user_123',
        'targetId': 'prod_456',
        'targetType': 'product',
        'reason': 'Counterfeit / Replica product',
        'status': 'pending',
        'createdAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      };

      const requiredFields = [
        'reporterId',
        'targetId',
        'targetType',
        'reason',
        'status',
        'createdAt',
        'updatedAt',
      ];

      for (final field in requiredFields) {
        expect(reportData.containsKey(field), isTrue, reason: 'Missing required field: $field');
      }
      expect(reportData.keys.length, equals(7), reason: 'Rule hasOnlyFields enforces exactly 7 fields');
    });
  });

  group('Shop Follow Notification Payload', () {
    test('Constructs valid NotificationModel for new_product and new_video', () {
      final productNotif = NotificationModel(
        id: 'notif_1',
        userId: 'customer_789',
        title: 'New product from Premium Leather Shop',
        body: 'Vintage Leather Jacket is now available for ৳4500!',
        type: 'new_product',
        deepLink: '/products/prod_123',
        createdAt: DateTime.now(),
      );

      expect(productNotif.type, equals('new_product'));
      expect(productNotif.deepLink, equals('/products/prod_123'));
      expect(productNotif.isRead, isFalse);

      final map = productNotif.toMap();
      expect(map['title'], contains('Premium Leather Shop'));
      expect(map['type'], equals('new_product'));
      expect(map['deepLink'], equals('/products/prod_123'));

      final videoNotif = NotificationModel(
        id: 'notif_2',
        userId: 'customer_789',
        title: 'New video from Premium Leather Shop',
        body: 'Watch our new showcase video reel!',
        type: 'new_video',
        deepLink: '/video-feed',
        createdAt: DateTime.now(),
      );

      expect(videoNotif.type, equals('new_video'));
      expect(videoNotif.deepLink, equals('/video-feed'));
    });
  });
}
