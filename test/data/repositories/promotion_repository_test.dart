import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:chawa/data/repositories/promotion_repository.dart';
import 'package:chawa/data/models/promotion_model.dart';
import 'package:chawa/core/constants/firestore_paths.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late PromotionRepository promotionRepository;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    promotionRepository = PromotionRepository(firestore: fakeFirestore);
  });

  group('PromotionRepository - CRUD & Updates', () {
    test('createPromotion inserts new promotion document', () async {
      final now = DateTime.now();
      final promo = PromotionModel(
        id: '',
        title: 'Eid Flash Sale',
        subtitle: 'Up to 50% off',
        targetRole: 'customer',
        status: PromotionStatus.active,
        colors: ['#2563EB', '#3B82F6'],
        createdAt: now,
        updatedAt: now,
        ownerId: 'platform_admin',
        ownerType: 'platform',
      );

      final result = await promotionRepository.createPromotion(promo);
      expect(result.isSuccess, isTrue);
      final docId = result.value!;
      expect(docId, isNotEmpty);

      final doc = await fakeFirestore
          .collection(FirestorePaths.promotions)
          .doc(docId)
          .get();
      expect(doc.exists, isTrue);
      expect(doc.data()?['title'], 'Eid Flash Sale');
      expect(doc.data()?['status'], 'active');
    });

    test('updatePromotion modifies promotion fields and sets updatedAt', () async {
      final docRef = await fakeFirestore.collection(FirestorePaths.promotions).add({
        'title': 'Original Promo',
        'status': 'draft',
      });

      final result = await promotionRepository.updatePromotion(
        docRef.id,
        {'status': 'active', 'title': 'Updated Promo'},
      );
      expect(result.isSuccess, isTrue);

      final updatedDoc = await docRef.get();
      expect(updatedDoc.data()?['status'], 'active');
      expect(updatedDoc.data()?['title'], 'Updated Promo');
      expect(updatedDoc.data()?['updatedAt'], isNotNull);
    });
  });

  group('PromotionRepository - Stream & Date Filtering', () {
    test('streams promotions and respects targetRole and active status', () async {
      final now = DateTime.now();
      final past = now.subtract(const Duration(days: 2));
      final future = now.add(const Duration(days: 5));

      // 1. Active customer promo within date window
      await fakeFirestore.collection(FirestorePaths.promotions).doc('promo_1').set({
        'title': 'Customer Active',
        'subtitle': 'Live now',
        'targetRole': 'customer',
        'status': 'active',
        'colors': ['#FF0000', '#00FF00'],
        'startDate': Timestamp.fromDate(past),
        'endDate': Timestamp.fromDate(future),
        'createdAt': Timestamp.fromDate(past),
        'updatedAt': Timestamp.fromDate(past),
        'ownerId': 'admin_1',
        'ownerType': 'platform',
      });

      // 2. Draft promo (should be filtered out when targetRole is requested)
      await fakeFirestore.collection(FirestorePaths.promotions).doc('promo_2').set({
        'title': 'Customer Draft',
        'subtitle': 'Not live',
        'targetRole': 'customer',
        'status': 'draft',
        'colors': ['#0000FF'],
        'startDate': Timestamp.fromDate(past),
        'createdAt': Timestamp.fromDate(past),
        'updatedAt': Timestamp.fromDate(past),
        'ownerId': 'admin_1',
        'ownerType': 'platform',
      });

      // 3. Expired promo (endDate in the past)
      await fakeFirestore.collection(FirestorePaths.promotions).doc('promo_3').set({
        'title': 'Customer Expired',
        'subtitle': 'Old',
        'targetRole': 'customer',
        'status': 'active',
        'colors': ['#000000'],
        'startDate': Timestamp.fromDate(past),
        'endDate': Timestamp.fromDate(past.add(const Duration(hours: 1))),
        'createdAt': Timestamp.fromDate(past),
        'updatedAt': Timestamp.fromDate(past),
        'ownerId': 'admin_1',
        'ownerType': 'platform',
      });

      final promotions = await promotionRepository
          .streamPromotions(targetRole: 'customer')
          .first;

      // Only promo_1 should be returned (promo_2 is draft, promo_3 is expired)
      expect(promotions.length, 1);
      expect(promotions.first.id, 'promo_1');
      expect(promotions.first.title, 'Customer Active');
    });
  });
}
