import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:chawa/data/repositories/rider_repository.dart';
import 'package:chawa/data/repositories/order_repository.dart';
import 'package:chawa/core/constants/firestore_paths.dart';
import 'package:chawa/data/models/enums/order_status.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late OrderRepository orderRepository;
  late RiderRepository riderRepository;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    orderRepository = OrderRepository(firestore: fakeFirestore);
    riderRepository = RiderRepository(
      firestore: fakeFirestore,
      orderRepository: orderRepository,
    );
  });

  group('RiderRepository - Online Status & Duty State', () {
    test('setOnlineStatus updates user document and watchOnlineStatus streams change', () async {
      const riderUid = 'rider_777';
      await fakeFirestore.collection(FirestorePaths.users).doc(riderUid).set({
        'fullName': 'Test Rider',
        'isOnline': false,
      });

      final initialStream = riderRepository.watchOnlineStatus(riderUid);
      expect(await initialStream.first, isFalse);

      final toggleResult = await riderRepository.setOnlineStatus(riderUid, true);
      expect(toggleResult.isSuccess, isTrue);

      final userDoc = await fakeFirestore
          .collection(FirestorePaths.users)
          .doc(riderUid)
          .get();
      expect(userDoc.data()?['isOnline'], isTrue);
      expect(userDoc.data()?['lastStatusChange'], isNotNull);

      final updatedStatus = await riderRepository.watchOnlineStatus(riderUid).first;
      expect(updatedStatus, isTrue);
    });
  });

  group('RiderRepository - Active Delivery Query', () {
    test('returns order when rider has active delivery assigned', () async {
      const riderUid = 'rider_active_1';
      const orderId = 'order_active_101';

      await fakeFirestore.collection(FirestorePaths.orders).doc(orderId).set({
        'id': orderId,
        'orderNumber': 'ORD-101',
        'riderId': riderUid,
        'customerId': 'customer_1',
        'shopId': 'shop_1',
        'shopName': 'Shop A',
        'customerName': 'Customer A',
        'customerPhone': '+8801700000001',
        'deliveryAddress': {'street': 'Dhanmondi 27', 'area': 'Dhaka'},
        'items': [],
        'subtotal': 500.0,
        'deliveryFee': 60.0,
        'discount': 0.0,
        'total': 560.0,
        'paymentMethod': 'cod',
        'paymentStatus': 'pending',
        'status': OrderStatus.outForDelivery.name,
        'createdAt': Timestamp.now(),
        'updatedAt': Timestamp.now(),
      });

      final result = await riderRepository.getRiderActiveOrder(riderUid);
      expect(result.isSuccess, isTrue);
      expect(result.value, isNotNull);
      expect(result.value!.id, orderId);
      expect(result.value!.status, OrderStatus.outForDelivery);
    });

    test('returns null when rider has no active delivery', () async {
      const riderUid = 'rider_idle_1';
      final result = await riderRepository.getRiderActiveOrder(riderUid);
      expect(result.isSuccess, isTrue);
      expect(result.value, isNull);
    });
  });

  group('RiderRepository - Stats and Earnings Computation', () {
    test('computes delivered earnings and reads rider profile rating', () async {
      const riderUid = 'rider_stats_1';

      // Setup rider profile
      await fakeFirestore.collection('riderProfiles').doc(riderUid).set({
        'rating': 4.8,
        'ratingCount': 25,
        'completedDeliveries': 25,
      });

      // Seed 2 delivered orders
      final now = DateTime.now();
      await fakeFirestore.collection(FirestorePaths.orders).doc('ord_d1').set({
        'riderId': riderUid,
        'status': OrderStatus.delivered.name,
        'riderEarning': 70.0,
        'deliveredAt': Timestamp.fromDate(now),
      });

      await fakeFirestore.collection(FirestorePaths.orders).doc('ord_d2').set({
        'riderId': riderUid,
        'status': OrderStatus.delivered.name,
        'riderEarning': 80.0,
        'deliveredAt': Timestamp.fromDate(now),
      });

      final statsResult = await riderRepository.getRiderStats(riderUid);
      expect(statsResult.isSuccess, isTrue);
      final stats = statsResult.value!;

      expect(stats['completedCount'], 2);
      expect(stats['totalEarnings'], 150);
      expect(stats['avgPerDelivery'], 75);
      expect(stats['rating'], 4.8);
      expect(stats['ratingCount'], 25);
    });
  });

  group('RiderRepository - Admin Review Flow', () {
    test('admin approval updates both rider profile and user record to active', () async {
      const riderUid = 'rider_applicant_1';

      await fakeFirestore.collection('riderProfiles').doc(riderUid).set({
        'uid': riderUid,
        'status': 'submitted',
        'vehicleType': 'motorcycle',
      });

      await fakeFirestore.collection(FirestorePaths.users).doc(riderUid).set({
        'accountStatus': 'pending_verification',
        'verificationStatus': 'pending',
      });

      final reviewResult = await riderRepository.reviewRiderApplication(
        uid: riderUid,
        newStatus: 'approved',
      );
      expect(reviewResult.isSuccess, isTrue);

      final profileSnap = await fakeFirestore
          .collection('riderProfiles')
          .doc(riderUid)
          .get();
      expect(profileSnap.data()?['status'], 'approved');

      final userSnap = await fakeFirestore
          .collection(FirestorePaths.users)
          .doc(riderUid)
          .get();
      expect(userSnap.data()?['accountStatus'], 'active');
      expect(userSnap.data()?['verificationStatus'], 'approved');
    });

    test('admin rejection writes suspensionReason and rejected status', () async {
      const riderUid = 'rider_applicant_2';

      await fakeFirestore.collection('riderProfiles').doc(riderUid).set({
        'uid': riderUid,
        'status': 'submitted',
      });

      await fakeFirestore.collection(FirestorePaths.users).doc(riderUid).set({
        'accountStatus': 'pending_verification',
      });

      final reviewResult = await riderRepository.reviewRiderApplication(
        uid: riderUid,
        newStatus: 'rejected',
        rejectionReason: 'Invalid driving license document',
      );
      expect(reviewResult.isSuccess, isTrue);

      final profileSnap = await fakeFirestore
          .collection('riderProfiles')
          .doc(riderUid)
          .get();
      expect(profileSnap.data()?['status'], 'rejected');
      expect(profileSnap.data()?['rejectionReason'], 'Invalid driving license document');

      final userSnap = await fakeFirestore
          .collection(FirestorePaths.users)
          .doc(riderUid)
          .get();
      expect(userSnap.data()?['accountStatus'], 'rejected');
      expect(userSnap.data()?['suspensionReason'], 'Invalid driving license document');
    });
  });

  group('RiderRepository - COD Payment Confirmation Invariant (R7)', () {
    test('enforces cash collection confirmation for COD orders before completion', () async {
      final failResult = await riderRepository.completeDeliveryWithPaymentConfirmation(
        orderId: 'order_cod_1',
        riderId: 'rider_1',
        isCod: true,
        paymentConfirmed: false,
      );

      expect(failResult.isFailure, isTrue);
      expect(
        failResult.error,
        contains('You must confirm cash collection before completing COD delivery.'),
      );
    });
  });
}
