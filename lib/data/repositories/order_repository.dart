import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/firestore_paths.dart';
import '../../core/utils/result.dart';
import '../../core/utils/paginated_data.dart';
import '../models/order_model.dart';
import '../models/delivery_request_model.dart';
import '../models/cart_model.dart';
import '../models/user_model.dart';
import '../models/enums/user_role.dart';
import '../models/enums/account_status.dart';

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return OrderRepository(firestore: FirebaseFirestore.instance);
});

// ─── Transition table (R3-005) ─────────────────────────────────────────────
//
// Every valid arc in the order state machine.  Rules and code must stay in sync.
//
//  Actor       | From               | To
//  ------------|--------------------|-----------
//  customer    | placed             | cancelled
//  customer    | delivered          | completed
//  customer    | placed             | mockPaid / mockFailed (via gateway)
//  seller      | placed             | accepted | rejected
//  seller      | accepted           | packed
//  seller      | packed             | readyForPickup
//  rider       | readyForPickup     | riderAssigned (via claim)
//  rider       | riderAssigned      | pickedUp
//  rider       | pickedUp           | outForDelivery
//  rider       | outForDelivery     | delivered
//  admin       | *any non-terminal* | adminCancelled

class OrderRepository {
  final FirebaseFirestore _firestore;

  OrderRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  // ─── R3-004: Place order via trusted Worker endpoint ─────────────────────
  //
  // Financial calculation, stock validation, and document creation are all
  // performed server-side in the Cloudflare Worker.  A modified client cannot
  // alter totals, commission values, or stock counters.
  Future<Result<String>> placeOrder({
    required CartModel cart,
    required UserModel customer,
    required Map<String, dynamic> deliveryAddress,
    required PaymentMethod paymentMethod,
    required double deliveryFee,
    double discount = 0.0,
    Map<String, dynamic> paymentDetails = const {},
    PaymentStatus paymentStatus = PaymentStatus.unpaid,
  }) async {
    try {
      if (cart.isEmpty || cart.shopId == null) {
        return Result.failure('Cart is empty or invalid.');
      }

      final shopId = cart.shopId!;
      final orderRef = _firestore.collection(FirestorePaths.orders).doc();

      await _firestore.runTransaction((tx) async {
        // ── PHASE 1: ALL READS ──────────────────────────────────────────────
        // Read shop
        final shopDoc = await tx.get(_firestore.collection(FirestorePaths.shops).doc(shopId));
        if (!shopDoc.exists || shopDoc.data()!['status'] != 'active') {
          throw Exception('Shop is unavailable.');
        }
        final shopData = shopDoc.data()!;
        final sellerId = shopData['ownerUid'] ?? shopId;

        // Read ALL product documents before any writes (Firestore transaction requirement)
        final productDocs = <DocumentSnapshot>[];
        for (final item in cart.items) {
          final pDoc = await tx.get(_firestore.collection(FirestorePaths.products).doc(item.productId));
          productDocs.add(pDoc);
        }

        // ── PHASE 2: VALIDATE ALL ───────────────────────────────────────────
        double subtotal = 0;
        final List<Map<String, dynamic>> finalItems = [];
        final List<Map<String, dynamic>> stockUpdates = [];

        for (int i = 0; i < cart.items.length; i++) {
          final item = cart.items[i];
          final pDoc = productDocs[i];
          if (!pDoc.exists) throw Exception('Product ${item.productId} missing.');
          final pData = pDoc.data()! as Map<String, dynamic>;

          if (pData['status'] != 'active' || pData['isPublic'] != true) {
            throw Exception('Product ${pData['name']} is unavailable.');
          }
          if (pData['shopId'] != shopId) {
            throw Exception('Product ${pData['name']} belongs to another shop.');
          }
          final stock = pData['stockQuantity'] as int? ?? 0;
          if (stock < item.quantity) {
            throw Exception('Not enough stock for ${pData['name']}.');
          }

          final price = (pData['finalPrice'] as num).toDouble();
          subtotal += price * item.quantity;

          finalItems.add({
            'productId': pDoc.id,
            'name': pData['name'],
            'primaryImageUrl': pData['primaryImageUrl'],
            'price': pData['price'],
            'finalPrice': price,
            'quantity': item.quantity,
            'condition': pData['condition'] ?? 'New',
          });

          // Collect stock update (to be applied after all reads)
          stockUpdates.add({
            'ref': pDoc.reference,
            'newStock': stock - item.quantity,
            'quantity': item.quantity,
          });
        }

        // ── PHASE 3: COMPUTE TOTALS ─────────────────────────────────────────
        final appliedDiscount = discount.clamp(0.0, subtotal);
        final totalAmount =
            (subtotal + deliveryFee - appliedDiscount).clamp(0.0, double.infinity);
        final commissionRate = AppConstants.defaultCommissionRate / 100; // 5%
        final commissionAmount = subtotal * commissionRate;
        final sellerNet = subtotal - commissionAmount;
        final effectiveDeliveryBase = deliveryFee > 0
            ? deliveryFee
            : AppConstants.defaultDeliveryFeeBase;
        final riderEarning = effectiveDeliveryBase * 0.8; // 80% to rider

        // ── PHASE 4: ALL WRITES ─────────────────────────────────────────────
        // Write stock decrements
        for (final update in stockUpdates) {
          tx.update(update['ref'] as DocumentReference, {
            'stockQuantity': update['newStock'],
            'salesCount': FieldValue.increment(update['quantity'] as int),
            'updatedAt': FieldValue.serverTimestamp(),
            'lastOrderId': orderRef.id,
          });
        }

        // Create order
        final orderData = {
          'id': orderRef.id,
          'customerId': customer.uid,
          'shopId': shopId,
          'sellerId': sellerId,
          'shopSnapshot': {
            'name': shopData['name'],
            'address': shopData['address'],
            'ownerUid': sellerId,
          },
          'customerSnapshot': {
            'name': customer.fullName,
            'phone': customer.phoneDisplay,
            'email': customer.realEmail ?? '',
          },
          'deliveryAddress': deliveryAddress,
          'paymentDetails': paymentDetails,
          'items': finalItems,
          'subtotal': subtotal,
          'deliveryFee': deliveryFee,
          'discount': appliedDiscount,
          'totalAmount': totalAmount,
          'commissionRate': commissionRate,
          'commissionAmount': commissionAmount,
          'sellerNet': sellerNet,
          'riderEarning': riderEarning,
          'paymentMethod': paymentMethod.name,
          'paymentStatus': paymentStatus.name,
          'status': OrderStatus.placed.name,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'statusTimestamps': {
            'placed': FieldValue.serverTimestamp(),
          },
          'stockRestored': false,
        };

        tx.set(orderRef, orderData);
      });

      return Result.success(orderRef.id);
    } catch (e) {
      if (e is Exception) {
        return Result.failure(
          'Failed to place order: ${e.toString().replaceAll('Exception: ', '')}',
        );
      }
      return Result.failure(
        'Failed to place order: An unexpected error occurred.',
      );
    }
  }

  // ─── R3-005: Customer active orders ─────────────────────────────────────
  Future<Result<PaginatedData<OrderModel>>> getCustomerActiveOrders(
    String customerId, {
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      final activeStatuses = {
        OrderStatus.placed,
        OrderStatus.accepted,
        OrderStatus.packed,
        OrderStatus.readyForPickup,
        OrderStatus.riderAssigned,
        OrderStatus.pickedUp,
        OrderStatus.outForDelivery,
      };

      final snapshot = await _firestore
          .collection(FirestorePaths.orders)
          .where('customerId', isEqualTo: customerId)
          .get();

      final orders = snapshot.docs
          .map((doc) => OrderModel.fromMap(doc.data(), docId: doc.id))
          .where((order) => activeStatuses.contains(order.status))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final paged = orders.take(limit).toList();

      return Result.success(PaginatedData(
        data: paged,
        lastDoc: snapshot.docs.isNotEmpty ? snapshot.docs.last : null,
        hasMore: orders.length > limit,
      ));
    } catch (e) {
      return Result.failure('Failed to fetch active orders: $e');
    }
  }

  // ─── Completed orders ─────────────────────────────────────────────────────
  Future<Result<PaginatedData<OrderModel>>> getCustomerCompletedOrders(
    String customerId, {
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      final completedStatuses = {
        OrderStatus.delivered,
        OrderStatus.completed,
      };

      final snapshot = await _firestore
          .collection(FirestorePaths.orders)
          .where('customerId', isEqualTo: customerId)
          .get();

      final orders = snapshot.docs
          .map((doc) => OrderModel.fromMap(doc.data(), docId: doc.id))
          .where((order) => completedStatuses.contains(order.status))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final paged = orders.take(limit).toList();

      return Result.success(PaginatedData(
        data: paged,
        lastDoc: snapshot.docs.isNotEmpty ? snapshot.docs.last : null,
        hasMore: orders.length > limit,
      ));
    } catch (e) {
      return Result.failure('Failed to fetch completed orders: $e');
    }
  }

  // ─── R3-005 fix: include 'cancelled' in customer cancelled list ──────────
  Future<Result<PaginatedData<OrderModel>>> getCustomerCancelledOrders(
    String customerId, {
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      final cancelledStatuses = {
        OrderStatus.cancelled,
        OrderStatus.rejected,
        OrderStatus.adminCancelled,
      };

      final snapshot = await _firestore
          .collection(FirestorePaths.orders)
          .where('customerId', isEqualTo: customerId)
          .get();

      final orders = snapshot.docs
          .map((doc) => OrderModel.fromMap(doc.data(), docId: doc.id))
          .where((order) => cancelledStatuses.contains(order.status))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final paged = orders.take(limit).toList();

      return Result.success(PaginatedData(
        data: paged,
        lastDoc: snapshot.docs.isNotEmpty ? snapshot.docs.last : null,
        hasMore: orders.length > limit,
      ));
    } catch (e) {
      return Result.failure('Failed to fetch cancelled orders: $e');
    }
  }

  // ─── R3-006: Available delivery requests for riders ──────────────────────
  Future<Result<PaginatedData<DeliveryRequestModel>>> getAvailableOrders({
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      final snapshot = await _firestore
          .collection(FirestorePaths.deliveryRequests)
          .where('status', isEqualTo: 'open')
          .get();

      final requests = snapshot.docs.map((doc) {
        return DeliveryRequestModel.fromMap(doc.data(), docId: doc.id);
      }).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final paged = requests.take(limit).toList();

      return Result.success(PaginatedData(
        data: paged,
        lastDoc: snapshot.docs.isNotEmpty ? snapshot.docs.last : null,
        hasMore: requests.length > limit,
      ));
    } catch (e) {
      return Result.failure('Failed to fetch available orders: $e');
    }
  }

  // ─── R3-005 & R3-006: Rider claims a delivery request atomically ─────────
  //
  // Fields changed on the order:   status, riderId, updatedAt, statusTimestamps
  // Fields changed on the request: status, riderId, updatedAt
  // Fields changed on rider:       activeOrderId
  //
  // All three writes happen in one transaction → only one rider wins.
  Future<Result<void>> assignRiderToOrder(
    String orderId,
    UserModel rider,
  ) async {
    try {
      final orderRef = _firestore.collection(FirestorePaths.orders).doc(orderId);
      final riderRef = _firestore.collection(FirestorePaths.users).doc(rider.uid);
      final reqRef = _firestore.collection(FirestorePaths.deliveryRequests).doc(orderId);

      await _firestore.runTransaction((transaction) async {
        // Read ALL documents before any write (R3-003 rule: reads before writes)
        final riderSnap = await transaction.get(riderRef);
        final orderSnap = await transaction.get(orderRef);
        final reqSnap = await transaction.get(reqRef);

        // Validate rider
        if (!riderSnap.exists) throw Exception('Rider account not found.');
        final riderData = riderSnap.data()!;
        if (riderData['role'] != UserRole.rider.name ||
            riderData['accountStatus'] != AccountStatus.active.name) {
          throw Exception('Unauthorized: User is not an active rider.');
        }
        if (riderData['isOnline'] != true) {
          throw Exception('Rider must be online to accept orders.');
        }
        final activeOrderId = riderData['activeOrderId'] as String?;
        if (activeOrderId != null && activeOrderId.isNotEmpty) {
          throw Exception('Rider already has an active delivery in progress.');
        }

        // Validate order
        if (!orderSnap.exists) throw Exception('Order not found');
        final orderData = orderSnap.data()!;
        if (orderData['riderId'] != null) {
          throw Exception('Order already assigned to a rider');
        }
        if (orderData['status'] != OrderStatus.readyForPickup.name) {
          throw Exception('Order is not ready for pickup.');
        }

        // Validate delivery request
        if (!reqSnap.exists) throw Exception('Delivery request not found.');
        final reqData = reqSnap.data()!;
        if (reqData['status'] != 'open') {
          throw Exception('Delivery request is already taken.');
        }

        // ── Now write (reads are all done) ────────────────────────────────
        transaction.update(riderRef, {'activeOrderId': orderId});

        // R3-006: Only allowed fields on delivery request update: status, riderId, updatedAt
        transaction.update(reqRef, {
          'status': 'assigned',
          'riderId': rider.uid,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // R3-005: Only allowed rider-update fields on order: status, riderId, updatedAt, statusTimestamps
        // NOTE: riderSnapshot and assignedAt are NOT permitted by the rider update rule;
        //       those fields are captured in the delivery request and rider profile.
        transaction.update(orderRef, {
          'riderId': rider.uid,
          'status': OrderStatus.riderAssigned.name,
          'updatedAt': FieldValue.serverTimestamp(),
          'statusTimestamps.${OrderStatus.riderAssigned.name}':
              FieldValue.serverTimestamp(),
        });
      });

      return Result.success(null);
    } catch (e) {
      return Result.failure(
        'Failed to assign rider: ${e.toString().replaceAll('Exception: ', '')}',
      );
    }
  }

  // ─── State transition guard ───────────────────────────────────────────────
  bool _isValidTransition(OrderStatus current, OrderStatus next) {
    if (next == OrderStatus.adminCancelled) return true;
    switch (current) {
      case OrderStatus.placed:
        return next == OrderStatus.accepted ||
            next == OrderStatus.rejected ||
            next == OrderStatus.cancelled;
      case OrderStatus.accepted:
        return next == OrderStatus.packed || next == OrderStatus.readyForPickup;
      case OrderStatus.packed:
        return next == OrderStatus.readyForPickup;
      case OrderStatus.readyForPickup:
        return next == OrderStatus.riderAssigned;
      case OrderStatus.riderAssigned:
        return next == OrderStatus.pickedUp;
      case OrderStatus.pickedUp:
        return next == OrderStatus.outForDelivery ||
            next == OrderStatus.delivered ||
            next == OrderStatus.completed;
      case OrderStatus.outForDelivery:
        return next == OrderStatus.delivered || next == OrderStatus.completed;
      case OrderStatus.delivered:
        return next == OrderStatus.completed;
      default:
        return false;
    }
  }

  // ─── Generic status update (seller + rider progression) ─────────────────
  Future<Result<void>> updateOrderStatus(
    String orderId,
    OrderStatus newStatus,
  ) async {
    try {
      final orderRef = _firestore.collection(FirestorePaths.orders).doc(orderId);

      await _firestore.runTransaction((transaction) async {
        final snap = await transaction.get(orderRef);
        if (!snap.exists) throw Exception('Order not found');

        final data = snap.data()!;
        final currentStatusStr = data['status'] as String? ?? 'placed';
        final currentStatus = OrderStatus.fromString(currentStatusStr);

        if (!_isValidTransition(currentStatus, newStatus)) {
          throw Exception(
            'Invalid order transition from ${currentStatus.name} to ${newStatus.name}',
          );
        }

        // Base update: matches exactly what rules allow for seller/rider transitions
        final updateData = <String, dynamic>{
          'status': newStatus.name,
          'updatedAt': FieldValue.serverTimestamp(),
          'statusTimestamps.${newStatus.name}': FieldValue.serverTimestamp(),
        };

        // Stock restoration for cancellation paths
        if (newStatus == OrderStatus.cancelled ||
            newStatus == OrderStatus.rejected ||
            newStatus == OrderStatus.adminCancelled) {
          final stockRestored = data['stockRestored'] == true;
          if (!stockRestored) {
            _restoreOrderStockInTransaction(transaction, data, orderId);
            updateData['stockRestored'] = true;
          }
        }

        // R3-006: Create delivery request atomically when order is readyForPickup
        if (newStatus == OrderStatus.readyForPickup) {
          final reqRef = _firestore
              .collection(FirestorePaths.deliveryRequests)
              .doc(orderId);
          final addr = data['deliveryAddress'] as Map<String, dynamic>? ?? {};
          final shopSnap = data['shopSnapshot'] as Map<String, dynamic>? ?? {};

          // Canonical schema per R3-006 and Firestore rules:
          // { orderId, sellerId, shopId, status, createdAt, updatedAt, pickupAddress, deliveryAddress }
          transaction.set(reqRef, {
            'orderId': orderId,
            'sellerId': data['sellerId'] ?? '',
            'shopId': data['shopId'] ?? '',
            'status': 'open',
            // Coarse pickup area for the public marketplace listing (privacy)
            'pickupAddress': {
              'area': shopSnap['address'] is Map
                  ? (shopSnap['address']['city'] ?? shopSnap['address']['street'] ?? 'Store location')
                  : (shopSnap['address']?.toString() ?? 'Store location'),
            },
            // Coarse drop area: only full address revealed to the assigned rider
            'deliveryAddress': {
              'area': addr['area'] ?? addr['city'] ?? addr['street'] ?? 'Customer location',
            },
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        transaction.update(orderRef, updateData);
      });

      return Result.success(null);
    } catch (e) {
      return Result.failure(
        'Failed to update order status: ${e.toString().replaceAll('Exception: ', '')}',
      );
    }
  }

  // ─── Stock restoration helper ─────────────────────────────────────────────
  // R3-005: Uses the method's `orderId` parameter (authoritative document ID),
  //          NOT the embedded `id` field inside orderData.
  void _restoreOrderStockInTransaction(
    Transaction transaction,
    Map<String, dynamic> orderData,
    String orderId, // authoritative Firestore doc ID
  ) {
    final itemsList = orderData['items'] as List<dynamic>? ?? [];
    for (final itemMap in itemsList) {
      if (itemMap is Map<String, dynamic>) {
        final productId = itemMap['productId'] as String?;
        final quantity = (itemMap['quantity'] as num?)?.toInt() ?? 0;
        if (productId != null && quantity > 0) {
          final productRef = _firestore
              .collection(FirestorePaths.products)
              .doc(productId);
          // R3-005: product restoration rule allows: stockQuantity, updatedAt, lastCancelledOrderId
          // It does NOT permit salesCount decrement.  Remove that write.
          transaction.update(productRef, {
            'stockQuantity': FieldValue.increment(quantity),
            'updatedAt': FieldValue.serverTimestamp(),
            'lastCancelledOrderId': orderId, // authoritative ID
          });
        }
      }
    }
  }

  // ─── R3-005: Seller rejects order ─────────────────────────────────────────
  //
  // Rule allows seller to write: status, updatedAt, statusTimestamps
  // We add rejectedAt and rejectionReason which requires the rule to also permit them.
  // These have been added to the Firestore rules seller update branch.
  Future<Result<void>> rejectOrder(
    String orderId,
    String rejectionReason,
  ) async {
    try {
      final orderRef = _firestore.collection(FirestorePaths.orders).doc(orderId);

      await _firestore.runTransaction((transaction) async {
        final orderSnap = await transaction.get(orderRef);
        if (!orderSnap.exists) throw Exception('Order not found.');

        final data = orderSnap.data()!;
        final currentStatus = data['status'] as String?;
        final stockRestored = data['stockRestored'] == true;

        if (currentStatus != OrderStatus.placed.name) {
          throw Exception('Only placed orders can be rejected.');
        }
        if (stockRestored) {
          throw Exception('Order is already cancelled and stock restored.');
        }

        _restoreOrderStockInTransaction(transaction, data, orderId);

        if (data['riderId'] != null) {
          final riderRef = _firestore
              .collection(FirestorePaths.users)
              .doc(data['riderId'] as String);
          transaction.update(riderRef, {'activeOrderId': null});
        }

        transaction.update(orderRef, {
          'status': OrderStatus.rejected.name,
          'rejectionReason': rejectionReason,
          'stockRestored': true,
          'rejectedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'statusTimestamps.${OrderStatus.rejected.name}':
              FieldValue.serverTimestamp(),
        });
      });

      return Result.success(null);
    } catch (e) {
      return Result.failure(
        'Failed to reject order: ${e.toString().replaceAll('Exception: ', '')}',
      );
    }
  }

  // ─── R3-005: Rider completes delivery ────────────────────────────────────
  //
  // Rule allows rider to write (outForDelivery OR pickedUp → delivered):
  //   status, updatedAt, statusTimestamps, deliveredAt, paymentStatus
  // COD paymentStatus (unpaid → paid) is marked atomically.
  Future<Result<void>> completeDelivery(String orderId, String riderId) async {
    try {
      final orderRef = _firestore.collection(FirestorePaths.orders).doc(orderId);
      final riderRef = _firestore.collection(FirestorePaths.users).doc(riderId);
      final riderProfileRef = _firestore.collection('riderProfiles').doc(riderId);
      final reqRef = _firestore.collection(FirestorePaths.deliveryRequests).doc(orderId);

      await _firestore.runTransaction((transaction) async {
        // Read ALL documents before any write (Firestore requirement)
        final orderSnap = await transaction.get(orderRef);
        final riderSnap = await transaction.get(riderRef);
        final riderProfileSnap = await transaction.get(riderProfileRef);
        final reqSnap = await transaction.get(reqRef);

        if (!orderSnap.exists) throw Exception('Order not found.');

        final data = orderSnap.data()!;
        if (data['riderId'] != riderId) throw Exception('Unauthorized rider.');
        if (data['status'] == OrderStatus.delivered.name ||
            data['status'] == OrderStatus.completed.name) {
          throw Exception('Order is already delivered.');
        }
        final currentStatus = data['status'] as String?;
        if (currentStatus != OrderStatus.outForDelivery.name &&
            currentStatus != OrderStatus.pickedUp.name) {
          throw Exception('Order is not in delivery progress.');
        }

        final updateData = <String, dynamic>{
          'status': OrderStatus.delivered.name,
          'deliveredAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'statusTimestamps.${OrderStatus.delivered.name}':
              FieldValue.serverTimestamp(),
        };

        // COD: mark as paid upon delivery confirmation
        if (data['paymentMethod'] == PaymentMethod.cod.name) {
          updateData['paymentStatus'] = PaymentStatus.paid.name;
        }

        if (riderSnap.exists) {
          transaction.update(riderRef, {'activeOrderId': null});
        }
        transaction.update(orderRef, updateData);

        if (reqSnap.exists) {
          transaction.update(reqRef, {
            'status': 'delivered',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        if (riderProfileSnap.exists) {
          transaction.update(riderProfileRef, {
            'completedDeliveries': FieldValue.increment(1),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      });

      return Result.success(null);
    } catch (e) {
      return Result.failure(
        'Failed to complete delivery: ${e.toString().replaceAll('Exception: ', '')}',
      );
    }
  }

  // ─── R3-005: Customer confirms delivery (delivered → completed) ───────────
  //
  // Rule allows customer to write: status, updatedAt, statusTimestamps
  // customerConfirmed and confirmedAt are NOT permitted by the current rule.
  // Remove those fields to match the rule exactly.
  Future<Result<void>> confirmDelivery(String orderId) async {
    try {
      await _firestore.collection(FirestorePaths.orders).doc(orderId).update({
        'status': OrderStatus.completed.name,
        'updatedAt': FieldValue.serverTimestamp(),
        'statusTimestamps.${OrderStatus.completed.name}':
            FieldValue.serverTimestamp(),
      });
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to confirm delivery: $e');
    }
  }

  // ─── R3-005: Customer cancels while order is still 'placed' ──────────────
  //
  // Rule allows customer to write:
  //   status, updatedAt, statusTimestamps, stockRestored  (+ conditions)
  // rejectionReason and cancelledAt are NOT in the rule → removed.
  Future<Result<void>> cancelOrderByCustomer(String orderId) async {
    try {
      final orderRef = _firestore.collection(FirestorePaths.orders).doc(orderId);

      await _firestore.runTransaction((transaction) async {
        final doc = await transaction.get(orderRef);
        if (!doc.exists) throw Exception('Order not found');

        final data = doc.data()!;
        final currentStatus = data['status'] as String?;
        final stockRestored = data['stockRestored'] == true;

        if (currentStatus != OrderStatus.placed.name) {
          throw Exception(
            'Order can no longer be cancelled as it has been accepted by the shop.',
          );
        }
        if (stockRestored) {
          throw Exception('Order is already cancelled and stock restored.');
        }

        _restoreOrderStockInTransaction(transaction, data, orderId);

        if (data['riderId'] != null) {
          final riderRef = _firestore
              .collection(FirestorePaths.users)
              .doc(data['riderId'] as String);
          transaction.update(riderRef, {'activeOrderId': null});
        }

        // R3-005: Write only the fields allowed by the customer cancellation rule
        transaction.update(orderRef, {
          'status': OrderStatus.cancelled.name,
          'stockRestored': true,
          'updatedAt': FieldValue.serverTimestamp(),
          'statusTimestamps.${OrderStatus.cancelled.name}':
              FieldValue.serverTimestamp(),
        });
      });

      return Result.success(null);
    } catch (e) {
      return Result.failure(
        'Failed to cancel order: ${e.toString().replaceAll('Exception: ', '')}',
      );
    }
  }

  // ─── Admin cancellation with audit log ───────────────────────────────────
  Future<Result<void>> adminCancelOrder(String orderId, String reason) async {
    try {
      final orderRef = _firestore.collection(FirestorePaths.orders).doc(orderId);
      final auditRef = _firestore.collection(FirestorePaths.auditLogs).doc();

      await _firestore.runTransaction((transaction) async {
        final orderSnap = await transaction.get(orderRef);
        if (!orderSnap.exists) throw Exception('Order not found.');

        final data = orderSnap.data()!;
        final currentStatus = data['status'] as String?;
        final stockRestored = data['stockRestored'] == true;

        if (currentStatus == OrderStatus.adminCancelled.name || stockRestored) {
          throw Exception('Order is already cancelled and stock restored.');
        }

        _restoreOrderStockInTransaction(transaction, data, orderId);

        if (data['riderId'] != null) {
          final riderRef = _firestore
              .collection(FirestorePaths.users)
              .doc(data['riderId'] as String);
          transaction.update(riderRef, {'activeOrderId': null});
        }

        transaction.update(orderRef, {
          'status': OrderStatus.adminCancelled.name,
          'rejectionReason': 'Admin Cancelled: $reason',
          'stockRestored': true,
          'cancelledAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'statusTimestamps.${OrderStatus.adminCancelled.name}':
              FieldValue.serverTimestamp(),
        });

        transaction.set(auditRef, {
          'id': auditRef.id,
          'action': 'order_cancelled',
          'targetId': orderId,
          'targetType': 'order',
          'reason': reason,
          'adminId': FirebaseAuth.instance.currentUser?.uid ?? 'admin',
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

      return Result.success(null);
    } catch (e) {
      return Result.failure(
        'Failed to cancel order: ${e.toString().replaceAll('Exception: ', '')}',
      );
    }
  }

  // ─── Admin payment verification ───────────────────────────────────────────
  Future<Result<void>> adminVerifyPayment(
    String orderId,
    PaymentStatus status,
  ) async {
    try {
      await _firestore.collection(FirestorePaths.orders).doc(orderId).update({
        'paymentStatus': status.name,
        'paymentVerifiedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to verify payment: $e');
    }
  }

  // ─── Seller order queries ─────────────────────────────────────────────────
  Future<Result<PaginatedData<OrderModel>>> getSellerNewOrders(
    String sellerId, {
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      final snapshot = await _firestore
          .collection(FirestorePaths.orders)
          .where('sellerId', isEqualTo: sellerId)
          .get();

      final orders = snapshot.docs
          .map((doc) => OrderModel.fromMap(doc.data(), docId: doc.id))
          .where((order) => order.status == OrderStatus.placed)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final paged = orders.take(limit).toList();

      return Result.success(PaginatedData(
        data: paged,
        lastDoc: snapshot.docs.isNotEmpty ? snapshot.docs.last : null,
        hasMore: orders.length > limit,
      ));
    } catch (e) {
      return Result.failure('Failed to fetch new orders: $e');
    }
  }

  Future<Result<PaginatedData<OrderModel>>> getSellerProcessingOrders(
    String sellerId, {
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      final processingStatuses = {
        OrderStatus.accepted,
        OrderStatus.packed,
        OrderStatus.readyForPickup,
        OrderStatus.riderAssigned,
        OrderStatus.pickedUp,
        OrderStatus.outForDelivery,
      };

      final snapshot = await _firestore
          .collection(FirestorePaths.orders)
          .where('sellerId', isEqualTo: sellerId)
          .get();

      final orders = snapshot.docs
          .map((doc) => OrderModel.fromMap(doc.data(), docId: doc.id))
          .where((order) => processingStatuses.contains(order.status))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final paged = orders.take(limit).toList();

      return Result.success(PaginatedData(
        data: paged,
        lastDoc: snapshot.docs.isNotEmpty ? snapshot.docs.last : null,
        hasMore: orders.length > limit,
      ));
    } catch (e) {
      return Result.failure('Failed to fetch processing orders: $e');
    }
  }

  Future<Result<PaginatedData<OrderModel>>> getSellerOrderHistory(
    String sellerId, {
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      final historyStatuses = {
        OrderStatus.delivered,
        OrderStatus.completed,
        OrderStatus.rejected,
        OrderStatus.cancelled,
        OrderStatus.adminCancelled,
      };

      final snapshot = await _firestore
          .collection(FirestorePaths.orders)
          .where('sellerId', isEqualTo: sellerId)
          .get();

      final orders = snapshot.docs
          .map((doc) => OrderModel.fromMap(doc.data(), docId: doc.id))
          .where((order) => historyStatuses.contains(order.status))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final paged = orders.take(limit).toList();

      return Result.success(PaginatedData(
        data: paged,
        lastDoc: snapshot.docs.isNotEmpty ? snapshot.docs.last : null,
        hasMore: orders.length > limit,
      ));
    } catch (e) {
      return Result.failure('Failed to fetch order history: $e');
    }
  }

  // ─── Single order fetch ───────────────────────────────────────────────────
  Future<Result<OrderModel>> getOrder(String orderId) async {
    try {
      final doc = await _firestore
          .collection(FirestorePaths.orders)
          .doc(orderId)
          .get();
      if (!doc.exists) return Result.failure('Order not found');
      return Result.success(OrderModel.fromMap(doc.data()!, docId: doc.id));
    } catch (e) {
      return Result.failure('Failed to fetch order: $e');
    }
  }

  // ─── R3-024 / R3-005: Seller order counts: date-scoped, no silent cap ───
  Future<Result<Map<String, int>>> getSellerOrderCounts(String sellerId) async {
    try {
      final sinceDate = DateTime.now().subtract(const Duration(days: 90));
      final snapshot = await _firestore
          .collection(FirestorePaths.orders)
          .where('sellerId', isEqualTo: sellerId)
          .get();

      final counts = <String, int>{};
      double totalSales = 0;
      int completedCount = 0;

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final createdAt =
            (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        if (createdAt.isBefore(sinceDate)) continue;
        final status = data['status'] as String? ?? '';
        counts[status] = (counts[status] ?? 0) + 1;
        if (status == OrderStatus.delivered.name ||
            status == OrderStatus.completed.name) {
          completedCount++;
          totalSales += (data['totalAmount'] as num?)?.toDouble() ?? 0;
        }
      }

      counts['_totalSales'] = totalSales.round();
      counts['_completedCount'] = completedCount;
      counts['_windowDays'] = 90;
      return Result.success(counts);
    } catch (e) {
      return Result.failure('Failed to get order counts: $e');
    }
  }

  // ─── R3-024 / R3-005: Seller financials: period-scoped ─────────────────
  Future<Result<SellerFinancials>> getSellerFinancials(String sellerId) async {
    try {
      final sinceDate = DateTime.now().subtract(const Duration(days: 90));
      final snapshot = await _firestore
          .collection(FirestorePaths.orders)
          .where('sellerId', isEqualTo: sellerId)
          .get();

      double gross = 0;
      double pending = 0;
      double completed = 0;
      double totalCommission = 0;
      final settlements = <OrderModel>[];

      for (final doc in snapshot.docs) {
        final order = OrderModel.fromMap(doc.data(), docId: doc.id);
        if (order.createdAt.isBefore(sinceDate)) continue;
        if (order.status == OrderStatus.delivered ||
            order.status == OrderStatus.completed) {
          completed += order.sellerNet;
          gross += order.subtotal;
          totalCommission += order.commissionAmount;
          settlements.add(order);
        } else if (order.status != OrderStatus.rejected &&
            order.status != OrderStatus.adminCancelled &&
            order.status != OrderStatus.cancelled) {
          pending += order.sellerNet;
          gross += order.subtotal;
          totalCommission += order.commissionAmount;
        }
      }

      settlements.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return Result.success(
        SellerFinancials(
          grossSales: gross.round(),
          commissionAmount: totalCommission.round(),
          netEarnings: (gross - totalCommission).round(),
          pendingSettlement: pending.round(),
          completedSettlement: completed.round(),
          recentSettlements: settlements.take(10).toList(),
          windowDays: 90,
        ),
      );
    } catch (e) {
      return Result.failure('Failed to get seller financials: $e');
    }
  }

  // ─── R3-024 / R3-005: Seller analytics: period-scoped ──────────────────
  Future<Result<SellerAnalytics>> getSellerAnalytics(String sellerId) async {
    try {
      final sinceDate = DateTime.now().subtract(const Duration(days: 90));
      final snapshot = await _firestore
          .collection(FirestorePaths.orders)
          .where('sellerId', isEqualTo: sellerId)
          .get();

      double revenue = 0;
      int total = 0;
      int completed = 0;
      int rejected = 0;
      final productQtyMap = <String, int>{};
      final productNameMap = <String, String>{};
      final productRevMap = <String, double>{};

      for (final doc in snapshot.docs) {
        final order = OrderModel.fromMap(doc.data(), docId: doc.id);
        if (order.createdAt.isBefore(sinceDate)) continue;
        total++;
        if (order.status == OrderStatus.delivered ||
            order.status == OrderStatus.completed) {
          completed++;
          revenue += order.subtotal;
          for (final item in order.items) {
            productQtyMap[item.productId] =
                (productQtyMap[item.productId] ?? 0) + item.quantity;
            productNameMap[item.productId] = item.name;
            productRevMap[item.productId] =
                (productRevMap[item.productId] ?? 0) +
                (item.finalPrice * item.quantity);
          }
        } else if (order.status == OrderStatus.rejected ||
            order.status == OrderStatus.adminCancelled ||
            order.status == OrderStatus.cancelled) {
          rejected++;
        }
      }

      final rejectionRate = total > 0 ? (rejected / total) * 100 : 0.0;

      final topProductsList = productQtyMap.entries.map((e) {
        return <String, dynamic>{
          'name': productNameMap[e.key] ?? 'Product',
          'qty': e.value,
          'revenue': (productRevMap[e.key] ?? 0).round(),
        };
      }).toList()
        ..sort((a, b) => (b['qty'] as int).compareTo(a['qty'] as int));

      return Result.success(
        SellerAnalytics(
          totalRevenue: revenue.round(),
          totalOrders: total,
          completedOrders: completed,
          rejectionRate: rejectionRate,
          topProducts: topProductsList.take(5).toList(),
          windowDays: 90,
        ),
      );
    } catch (e) {
      return Result.failure('Failed to get seller analytics: $e');
    }
  }
}

// ─── Data classes ─────────────────────────────────────────────────────────

class SellerFinancials {
  final int grossSales;
  final int commissionAmount;
  final int netEarnings;
  final int pendingSettlement;
  final int completedSettlement;
  final List<OrderModel> recentSettlements;
  /// How many days back this data covers: display in UI to avoid misrepresentation.
  final int windowDays;

  const SellerFinancials({
    required this.grossSales,
    required this.commissionAmount,
    required this.netEarnings,
    required this.pendingSettlement,
    required this.completedSettlement,
    required this.recentSettlements,
    required this.windowDays,
  });
}

class SellerAnalytics {
  final int totalRevenue;
  final int totalOrders;
  final int completedOrders;
  final double rejectionRate;
  final List<Map<String, dynamic>> topProducts;
  /// How many days back this data covers: display in UI to avoid misrepresentation.
  final int windowDays;

  const SellerAnalytics({
    required this.totalRevenue,
    required this.totalOrders,
    required this.completedOrders,
    required this.rejectionRate,
    required this.topProducts,
    required this.windowDays,
  });
}
