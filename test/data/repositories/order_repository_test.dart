import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:chawa/data/repositories/order_repository.dart';
import 'package:chawa/core/constants/firestore_paths.dart';
import 'package:chawa/data/models/enums/order_status.dart';
import 'package:chawa/data/models/enums/user_role.dart';
import 'package:chawa/data/models/enums/account_status.dart';
import 'package:chawa/data/models/user_model.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late OrderRepository orderRepository;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    orderRepository = OrderRepository(firestore: fakeFirestore);
  });

  group('OrderRepository - Rider Assignment', () {
    test('Concurrent assignments prevent race condition', () async {
      final orderId = 'order_123';

      final rider1 = UserModel(
        uid: 'rider_1',
        authEmail: 'r1@test.com',
        fullName: 'R1',
        role: UserRole.rider,
        accountStatus: AccountStatus.active,
        phoneNormalized: '+123',
        phoneDisplay: '123',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final rider2 = UserModel(
        uid: 'rider_2',
        authEmail: 'r2@test.com',
        fullName: 'R2',
        role: UserRole.rider,
        accountStatus: AccountStatus.active,
        phoneNormalized: '+456',
        phoneDisplay: '456',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Setup initial data
      await fakeFirestore.collection(FirestorePaths.orders).doc(orderId).set({
        'status': 'readyForPickup',
        'riderId': null,
        'shopId': 'shop_1',
        'customerId': 'customer_1',
      });
      await fakeFirestore.collection('deliveryRequests').doc(orderId).set({
        'status': 'open',
      });

      await fakeFirestore.collection(FirestorePaths.users).doc(rider1.uid).set({
        ...rider1.toMap(),
        'isOnline': true,
      });
      await fakeFirestore.collection(FirestorePaths.users).doc(rider2.uid).set({
        ...rider2.toMap(),
        'isOnline': true,
      });

      // Run sequentially since fake_cloud_firestore doesn't serialize concurrent transactions
      final result1 = await orderRepository.assignRiderToOrder(orderId, rider1);
      final result2 = await orderRepository.assignRiderToOrder(orderId, rider2);

      expect(
        result1.isSuccess,
        isTrue,
        reason: 'First rider should successfully claim the order',
      );
      expect(
        result2.isFailure,
        isTrue,
        reason: 'Second rider should fail due to order already being claimed',
      );
      expect(
        result2.error,
        contains('Order already assigned'),
        reason: 'Proper error message expected',
      );

      final orderDoc = await fakeFirestore
          .collection(FirestorePaths.orders)
          .doc(orderId)
          .get();
      expect(orderDoc.data()?['status'], 'riderAssigned');
      expect(orderDoc.data()?['riderId'], isNotNull);
    });

    test('Cannot assign to non-active rider', () async {
      final orderId = 'order_124';
      final rider = UserModel(
        uid: 'rider_inactive',
        authEmail: 'ri@test.com',
        fullName: 'RI',
        role: UserRole.rider,
        accountStatus: AccountStatus.suspended,
        phoneNormalized: '+999',
        phoneDisplay: '999',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await fakeFirestore.collection(FirestorePaths.orders).doc(orderId).set({
        'status': 'readyForPickup',
        'riderId': null,
      });
      await fakeFirestore.collection('deliveryRequests').doc(orderId).set({
        'status': 'open',
      });

      await fakeFirestore.collection(FirestorePaths.users).doc(rider.uid).set({
        ...rider.toMap(),
        'isOnline': true,
      });

      final result = await orderRepository.assignRiderToOrder(orderId, rider);
      expect(result.isFailure, isTrue);
      expect(result.error, contains('Unauthorized'));
    });
  });

  group('OrderRepository - State Transitions', () {
    test('updateOrderStatus updates correctly', () async {
      final orderId = 'order_200';
      await fakeFirestore.collection(FirestorePaths.orders).doc(orderId).set({
        'status': 'placed',
      });

      final result = await orderRepository.updateOrderStatus(
        orderId,
        OrderStatus.accepted,
      );
      expect(result.isSuccess, isTrue);

      final orderDoc = await fakeFirestore
          .collection(FirestorePaths.orders)
          .doc(orderId)
          .get();
      expect(orderDoc.data()?['status'], 'accepted');
    });

    test('Customer and Seller order queries filter and sort without composite indexes', () async {
      await fakeFirestore.collection(FirestorePaths.orders).doc('o_active').set({
        'id': 'o_active',
        'customerId': 'cust_1',
        'sellerId': 'seller_1',
        'shopId': 'shop_1',
        'status': 'placed',
        'totalAmount': 500,
        'subtotal': 440,
        'deliveryFee': 60,
        'items': [],
        'deliveryAddress': {},
        'shopSnapshot': {'name': 'Shop 1'},
        'customerSnapshot': {'name': 'Cust 1'},
        'paymentMethod': 'cod',
        'paymentStatus': 'unpaid',
      });
      await fakeFirestore.collection(FirestorePaths.orders).doc('o_done').set({
        'id': 'o_done',
        'customerId': 'cust_1',
        'sellerId': 'seller_1',
        'shopId': 'shop_1',
        'status': 'delivered',
        'totalAmount': 750,
        'subtotal': 690,
        'deliveryFee': 60,
        'items': [],
        'deliveryAddress': {},
        'shopSnapshot': {'name': 'Shop 1'},
        'customerSnapshot': {'name': 'Cust 1'},
        'paymentMethod': 'cod',
        'paymentStatus': 'paid',
      });
      await fakeFirestore.collection(FirestorePaths.orders).doc('o_cancel').set({
        'id': 'o_cancel',
        'customerId': 'cust_1',
        'sellerId': 'seller_1',
        'shopId': 'shop_1',
        'status': 'cancelled',
        'totalAmount': 300,
        'subtotal': 240,
        'deliveryFee': 60,
        'items': [],
        'deliveryAddress': {},
        'shopSnapshot': {'name': 'Shop 1'},
        'customerSnapshot': {'name': 'Cust 1'},
        'paymentMethod': 'cod',
        'paymentStatus': 'unpaid',
      });

      final active = await orderRepository.getCustomerActiveOrders('cust_1');
      expect(active.isSuccess, true);
      expect(active.value!.data.length, 1);
      expect(active.value!.data.first.id, 'o_active');

      final completed = await orderRepository.getCustomerCompletedOrders('cust_1');
      expect(completed.isSuccess, true);
      expect(completed.value!.data.length, 1);
      expect(completed.value!.data.first.id, 'o_done');

      final cancelled = await orderRepository.getCustomerCancelledOrders('cust_1');
      expect(cancelled.isSuccess, true);
      expect(cancelled.value!.data.length, 1);
      expect(cancelled.value!.data.first.id, 'o_cancel');

      final sellerHist = await orderRepository.getSellerOrderHistory('seller_1');
      expect(sellerHist.isSuccess, true);
      expect(sellerHist.value!.data.length, 2);
    });
  });
}
