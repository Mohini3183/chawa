import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:chawa/core/constants/firestore_paths.dart';
import 'package:chawa/data/repositories/order_repository.dart';
import 'package:chawa/data/repositories/rider_repository.dart';
import 'package:chawa/data/repositories/review_repository.dart';
import 'package:chawa/data/models/cart_model.dart';
import 'package:chawa/data/models/user_model.dart';
import 'package:chawa/data/models/review_model.dart';
import 'package:chawa/data/models/enums/order_status.dart';
import 'package:chawa/data/models/enums/payment_enums.dart';
import 'package:chawa/data/models/enums/user_role.dart';
import 'package:chawa/data/models/enums/account_status.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late OrderRepository orderRepository;
  late RiderRepository riderRepository;
  late ReviewRepository reviewRepository;

  late UserModel customer;
  late UserModel seller;
  late UserModel rider1;
  late UserModel rider2;
  const String shopId = 'shop_defense_001';
  const String productId = 'prod_defense_001';

  setUp(() async {
    fakeFirestore = FakeFirebaseFirestore();
    orderRepository = OrderRepository(firestore: fakeFirestore);
    riderRepository = RiderRepository(
      firestore: fakeFirestore,
      orderRepository: orderRepository,
    );
    reviewRepository = ReviewRepository(firestore: fakeFirestore);

    customer = UserModel(
      uid: 'customer_defense_001',
      authEmail: 'customer@chawa.com',
      fullName: 'Tahmid Customer',
      role: UserRole.customer,
      accountStatus: AccountStatus.active,
      phoneNormalized: '+8801711111111',
      phoneDisplay: '01711-111111',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    seller = UserModel(
      uid: 'seller_defense_001',
      authEmail: 'seller@chawa.com',
      fullName: 'Jamal Seller',
      role: UserRole.seller,
      accountStatus: AccountStatus.active,
      phoneNormalized: '+8801811111111',
      phoneDisplay: '01811-111111',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    rider1 = UserModel(
      uid: 'rider_defense_001',
      authEmail: 'rider1@chawa.com',
      fullName: 'Rafiq Rider',
      role: UserRole.rider,
      accountStatus: AccountStatus.active,
      phoneNormalized: '+8801911111111',
      phoneDisplay: '01911-111111',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    rider2 = UserModel(
      uid: 'rider_defense_002',
      authEmail: 'rider2@chawa.com',
      fullName: 'Karim Rider',
      role: UserRole.rider,
      accountStatus: AccountStatus.active,
      phoneNormalized: '+8801922222222',
      phoneDisplay: '01922-222222',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    // Seed Shop
    await fakeFirestore.collection(FirestorePaths.shops).doc(shopId).set({
      'id': shopId,
      'ownerUid': seller.uid,
      'name': 'Dhaka Premier Store',
      'status': 'active',
      'verificationStatus': 'approved',
      'address': {'city': 'Dhaka', 'street': 'Gulshan-2'},
      'ratingAverage': 4.8,
      'ratingCount': 25,
      'createdAt': DateTime.now(),
      'updatedAt': DateTime.now(),
    });

    // Seed Product with initial stock of 10
    await fakeFirestore.collection(FirestorePaths.products).doc(productId).set({
      'id': productId,
      'shopId': shopId,
      'sellerUid': seller.uid,
      'name': 'Organic Basmati Rice 5kg',
      'price': 600.0,
      'finalPrice': 550.0,
      'stockQuantity': 10,
      'salesCount': 0,
      'condition': 'New',
      'status': 'active',
      'isPublic': true,
      'primaryImageUrl': 'https://example.com/rice.png',
      'createdAt': DateTime.now(),
      'updatedAt': DateTime.now(),
    });

    // Seed User Documents
    await fakeFirestore.collection(FirestorePaths.users).doc(customer.uid).set(customer.toMap());
    await fakeFirestore.collection(FirestorePaths.users).doc(seller.uid).set(seller.toMap());
    await fakeFirestore.collection(FirestorePaths.users).doc(rider1.uid).set({
      ...rider1.toMap(),
      'isOnline': true,
    });
    await fakeFirestore.collection(FirestorePaths.users).doc(rider2.uid).set({
      ...rider2.toMap(),
      'isOnline': true,
    });
  });

  group('Pre-Defense Walkthrough: End-to-End Simulated Order Journey', () {
    test('Complete happy path: Customer Place -> Seller Pack -> Rider Deliver -> Customer Review', () async {
      // ───────────────────────────────────────────────────────────────────────
      // STEP 1: Customer Places Order
      // ───────────────────────────────────────────────────────────────────────
      final cart = CartModel(
        shopId: shopId,
        shopName: 'Dhaka Premier Store',
        items: const [
          CartItemModel(
            productId: productId,
            name: 'Organic Basmati Rice 5kg',
            price: 600.0,
            finalPrice: 550.0,
            quantity: 2,
            stockQuantity: 10,
            condition: 'New',
          ),
        ],
      );

      final deliveryAddress = {
        'street': 'Road 11, House 42',
        'area': 'Gulshan',
        'city': 'Dhaka',
        'phone': '01711-111111',
      };

      const deliveryFee = 60.0; // Inside Dhaka metro
      final placeResult = await orderRepository.placeOrder(
        cart: cart,
        customer: customer,
        deliveryAddress: deliveryAddress,
        paymentMethod: PaymentMethod.cod,
        deliveryFee: deliveryFee,
      );

      expect(placeResult.isSuccess, isTrue, reason: 'Order should be created successfully');
      final orderId = placeResult.value!;
      expect(orderId.isNotEmpty, isTrue);

      // Verify initial order doc
      final orderSnap1 = await fakeFirestore.collection(FirestorePaths.orders).doc(orderId).get();
      final orderData1 = orderSnap1.data()!;
      expect(orderData1['status'], equals(OrderStatus.placed.name));
      expect(orderData1['paymentStatus'], equals(PaymentStatus.unpaid.name));
      expect(orderData1['subtotal'], equals(1100.0)); // 550 * 2
      expect(orderData1['deliveryFee'], equals(60.0));
      expect(orderData1['totalAmount'], equals(1160.0));
      expect(orderData1['statusTimestamps']['placed'], isNotNull);

      // Verify stock was decremented from 10 to 8
      final productSnap1 = await fakeFirestore.collection(FirestorePaths.products).doc(productId).get();
      expect(productSnap1.data()!['stockQuantity'], equals(8));
      expect(productSnap1.data()!['salesCount'], equals(2));

      // ───────────────────────────────────────────────────────────────────────
      // STEP 2: Seller Receives, Accepts, and Packs the Order
      // ───────────────────────────────────────────────────────────────────────
      final sellerNewOrders = await orderRepository.getSellerNewOrders(seller.uid);
      expect(sellerNewOrders.isSuccess, isTrue);
      expect(sellerNewOrders.value!.data.any((o) => o.id == orderId), isTrue);

      // Seller accepts
      final acceptResult = await orderRepository.updateOrderStatus(orderId, OrderStatus.accepted);
      expect(acceptResult.isSuccess, isTrue);

      // Seller marks packed
      final packResult = await orderRepository.updateOrderStatus(orderId, OrderStatus.packed);
      expect(packResult.isSuccess, isTrue);

      // Seller marks ready for pickup (creates delivery request atomically)
      final readyResult = await orderRepository.updateOrderStatus(orderId, OrderStatus.readyForPickup);
      expect(readyResult.isSuccess, isTrue);

      // Verify order status
      final orderSnapReady = await fakeFirestore.collection(FirestorePaths.orders).doc(orderId).get();
      expect(orderSnapReady.data()!['status'], equals(OrderStatus.readyForPickup.name));

      // Verify canonical deliveryRequest exists
      final reqSnap = await fakeFirestore.collection(FirestorePaths.deliveryRequests).doc(orderId).get();
      expect(reqSnap.exists, isTrue, reason: 'Delivery request should be created on readyForPickup');
      final reqData = reqSnap.data()!;
      expect(reqData['status'], equals('open'));
      expect(reqData['sellerId'], equals(seller.uid));
      expect(reqData['shopId'], equals(shopId));
      expect(reqData['pickupAddress']['area'], isNotEmpty);
      expect(reqData['deliveryAddress']['area'], isNotEmpty);

      // ───────────────────────────────────────────────────────────────────────
      // STEP 3: Rider Discovers, Claims, and Delivers
      // ───────────────────────────────────────────────────────────────────────
      // Rider checks available queue
      final availableResult = await orderRepository.getAvailableOrders();
      expect(availableResult.isSuccess, isTrue);
      expect(availableResult.value!.data.any((r) => r.orderId == orderId), isTrue);

      // Rider 1 claims the order
      final claimResult = await orderRepository.assignRiderToOrder(orderId, rider1);
      expect(claimResult.isSuccess, isTrue, reason: 'Rider 1 successfully claims delivery');

      // Rider 2 tries to claim the same order concurrently (race condition test)
      final raceResult = await orderRepository.assignRiderToOrder(orderId, rider2);
      expect(raceResult.isFailure, isTrue, reason: 'Rider 2 must be rejected because order is claimed');

      // Verify rider 1 state
      final orderSnapClaimed = await fakeFirestore.collection(FirestorePaths.orders).doc(orderId).get();
      expect(orderSnapClaimed.data()!['status'], equals(OrderStatus.riderAssigned.name));
      expect(orderSnapClaimed.data()!['riderId'], equals(rider1.uid));

      final rider1Snap = await fakeFirestore.collection(FirestorePaths.users).doc(rider1.uid).get();
      expect(rider1Snap.data()!['activeOrderId'], equals(orderId));

      // Rider picks up from shop
      final pickupResult = await orderRepository.updateOrderStatus(orderId, OrderStatus.pickedUp);
      expect(pickupResult.isSuccess, isTrue);

      // Rider is out for delivery
      final outResult = await orderRepository.updateOrderStatus(orderId, OrderStatus.outForDelivery);
      expect(outResult.isSuccess, isTrue);

      // Rider arrives at customer door:
      // If COD and cash not confirmed -> failure
      final unconfirmedResult = await riderRepository.completeDeliveryWithPaymentConfirmation(
        orderId: orderId,
        riderId: rider1.uid,
        isCod: true,
        paymentConfirmed: false,
      );
      expect(unconfirmedResult.isFailure, isTrue, reason: 'Cannot complete COD without cash confirmation');

      // Now rider confirms cash collected
      final confirmedResult = await riderRepository.completeDeliveryWithPaymentConfirmation(
        orderId: orderId,
        riderId: rider1.uid,
        isCod: true,
        paymentConfirmed: true,
      );
      expect(confirmedResult.isSuccess, isTrue);

      // Verify delivered state and paymentStatus updated to paid
      final orderSnapDelivered = await fakeFirestore.collection(FirestorePaths.orders).doc(orderId).get();
      final deliveredData = orderSnapDelivered.data()!;
      expect(deliveredData['status'], equals(OrderStatus.delivered.name));
      expect(deliveredData['paymentStatus'], equals(PaymentStatus.paid.name));
      expect(deliveredData['deliveredAt'], isNotNull);

      // Verify rider activeOrderId is cleared
      final rider1SnapAfter = await fakeFirestore.collection(FirestorePaths.users).doc(rider1.uid).get();
      expect(rider1SnapAfter.data()!['activeOrderId'], isNull);

      // ───────────────────────────────────────────────────────────────────────
      // STEP 4: Customer Confirms Delivery & Submits 5-Star Review
      // ───────────────────────────────────────────────────────────────────────
      final confirmResult = await orderRepository.confirmDelivery(orderId);
      expect(confirmResult.isSuccess, isTrue);

      final orderSnapCompleted = await fakeFirestore.collection(FirestorePaths.orders).doc(orderId).get();
      expect(orderSnapCompleted.data()!['status'], equals(OrderStatus.completed.name));
      expect(orderSnapCompleted.data()!['statusTimestamps']['completed'], isNotNull);

      // Customer leaves review
      final review = ReviewModel(
        id: '',
        orderId: orderId,
        productId: productId,
        shopId: shopId,
        customerId: customer.uid,
        customerSnapshot: {'name': customer.fullName},
        rating: 5,
        comment: 'Fresh, fragrant rice! Super fast delivery!',
        createdAt: DateTime.now(),
      );

      final reviewResult = await reviewRepository.submitReview(review);
      expect(reviewResult.isSuccess, isTrue);

      // Verify review recorded in reviews collection
      final reviewsQuery = await fakeFirestore
          .collection(FirestorePaths.reviews)
          .where('orderId', isEqualTo: orderId)
          .get();
      expect(reviewsQuery.docs.length, equals(1));
      expect(reviewsQuery.docs.first.data()['rating'], equals(5));
    });

    test('Cancellation & Stock Restoration: Customer cancels placed order', () async {
      final cart = CartModel(
        shopId: shopId,
        shopName: 'Dhaka Premier Store',
        items: const [
          CartItemModel(
            productId: productId,
            name: 'Organic Basmati Rice 5kg',
            price: 600.0,
            finalPrice: 550.0,
            quantity: 3,
            stockQuantity: 10,
            condition: 'New',
          ),
        ],
      );

      final placeResult = await orderRepository.placeOrder(
        cart: cart,
        customer: customer,
        deliveryAddress: {'street': 'House 1', 'area': 'Banani', 'city': 'Dhaka'},
        paymentMethod: PaymentMethod.cod,
        deliveryFee: 60.0,
      );
      expect(placeResult.isSuccess, isTrue);
      final orderId = placeResult.value!;

      // Stock should have decreased by 3 (from 10 to 7)
      final pSnap1 = await fakeFirestore.collection(FirestorePaths.products).doc(productId).get();
      expect(pSnap1.data()!['stockQuantity'], equals(7));

      // Customer cancels
      final cancelResult = await orderRepository.cancelOrderByCustomer(orderId);
      expect(cancelResult.isSuccess, isTrue);

      // Stock should be restored back to 10
      final pSnap2 = await fakeFirestore.collection(FirestorePaths.products).doc(productId).get();
      expect(pSnap2.data()!['stockQuantity'], equals(10), reason: 'Stock must be restored on cancellation');

      final orderSnap = await fakeFirestore.collection(FirestorePaths.orders).doc(orderId).get();
      expect(orderSnap.data()!['status'], equals(OrderStatus.cancelled.name));
      expect(orderSnap.data()!['stockRestored'], isTrue);
    });

    test('State Machine Enforces Strict Validations and Blocks Invalid Jumps', () async {
      // Create order
      final cart = CartModel(
        shopId: shopId,
        shopName: 'Dhaka Premier Store',
        items: const [
          CartItemModel(
            productId: productId,
            name: 'Organic Basmati Rice 5kg',
            price: 600.0,
            finalPrice: 550.0,
            quantity: 1,
            stockQuantity: 10,
            condition: 'New',
          ),
        ],
      );

      final placeResult = await orderRepository.placeOrder(
        cart: cart,
        customer: customer,
        deliveryAddress: {'street': 'House 1', 'area': 'Uttara', 'city': 'Dhaka'},
        paymentMethod: PaymentMethod.cod,
        deliveryFee: 60.0,
      );
      final orderId = placeResult.value!;

      // Invalid jump: placed -> delivered
      final invalidJump = await orderRepository.updateOrderStatus(orderId, OrderStatus.delivered);
      expect(invalidJump.isFailure, isTrue);
      expect(invalidJump.error, contains('Invalid order transition'));

      // Move to accepted
      await orderRepository.updateOrderStatus(orderId, OrderStatus.accepted);

      // Cannot cancel once accepted
      final cancelLate = await orderRepository.cancelOrderByCustomer(orderId);
      expect(cancelLate.isFailure, isTrue);
    });

    test('Fast-track packing: Seller directly marks accepted -> readyForPickup', () async {
      final cart = CartModel(
        shopId: shopId,
        shopName: 'Dhaka Premier Store',
        items: const [
          CartItemModel(
            productId: productId,
            name: 'Organic Basmati Rice 5kg',
            price: 600.0,
            finalPrice: 550.0,
            quantity: 1,
            stockQuantity: 8,
            condition: 'New',
          ),
        ],
      );

      final placeResult = await orderRepository.placeOrder(
        cart: cart,
        customer: customer,
        deliveryAddress: {'street': 'House 2', 'area': 'Banani', 'city': 'Dhaka'},
        paymentMethod: PaymentMethod.cod,
        deliveryFee: 60.0,
      );
      final orderId = placeResult.value!;

      // Seller accepts
      await orderRepository.updateOrderStatus(orderId, OrderStatus.accepted);

      // Fast-track: Seller marks readyForPickup directly from accepted (skipping intermediate packed)
      final fastTrackReady = await orderRepository.updateOrderStatus(orderId, OrderStatus.readyForPickup);
      expect(fastTrackReady.isSuccess, isTrue, reason: 'Seller should be able to mark readyForPickup directly from accepted');

      // Verify deliveryRequest exists and is open
      final reqSnap = await fakeFirestore.collection(FirestorePaths.deliveryRequests).doc(orderId).get();
      expect(reqSnap.exists, isTrue);
      expect(reqSnap.data()!['status'], equals('open'));
    });

    test('Direct Delivery Completion: Rider completes directly from pickedUp state', () async {
      final cart = CartModel(
        shopId: shopId,
        shopName: 'Dhaka Premier Store',
        items: const [
          CartItemModel(
            productId: productId,
            name: 'Organic Basmati Rice 5kg',
            price: 600.0,
            finalPrice: 550.0,
            quantity: 1,
            stockQuantity: 7,
            condition: 'New',
          ),
        ],
      );

      final placeResult = await orderRepository.placeOrder(
        cart: cart,
        customer: customer,
        deliveryAddress: {'street': 'House 3', 'area': 'Dhanmondi', 'city': 'Dhaka'},
        paymentMethod: PaymentMethod.cod,
        deliveryFee: 60.0,
      );
      final orderId = placeResult.value!;

      // Setup order to pickedUp
      await orderRepository.updateOrderStatus(orderId, OrderStatus.accepted);
      await orderRepository.updateOrderStatus(orderId, OrderStatus.readyForPickup);
      await orderRepository.assignRiderToOrder(orderId, rider1);
      await orderRepository.updateOrderStatus(orderId, OrderStatus.pickedUp);

      // Rider uses "Already at Customer? Complete Now" directly from pickedUp
      final completeDirectResult = await riderRepository.completeDeliveryWithPaymentConfirmation(
        orderId: orderId,
        riderId: rider1.uid,
        isCod: true,
        paymentConfirmed: true,
      );
      expect(completeDirectResult.isSuccess, isTrue, reason: 'Rider must be able to complete delivery directly from pickedUp');

      // Verify order delivered
      final orderSnap = await fakeFirestore.collection(FirestorePaths.orders).doc(orderId).get();
      expect(orderSnap.data()!['status'], equals(OrderStatus.delivered.name));
      expect(orderSnap.data()!['paymentStatus'], equals(PaymentStatus.paid.name));
    });
  });
}
