import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/firestore_paths.dart';
import '../../core/utils/result.dart';
import '../models/order_model.dart';
import 'auth_repository.dart';
import 'order_repository.dart';

final riderRepositoryProvider = Provider<RiderRepository>((ref) {
  return RiderRepository(
    firestore: FirebaseFirestore.instance,
    orderRepository: ref.read(orderRepositoryProvider),
  );
});

final riderStatsProvider = FutureProvider.autoDispose<Map<String, dynamic>>((
  ref,
) async {
  final authRepo = ref.watch(authRepositoryProvider);
  final user = authRepo.currentUser;
  if (user == null) return {};

  final repo = ref.watch(riderRepositoryProvider);
  final result = await repo.getRiderStats(user.uid);
  if (result.isFailure) throw result.error!;
  return result.value!;
});

class RiderRepository {
  final FirebaseFirestore _firestore;
  final OrderRepository _orderRepository;

  RiderRepository({
    required FirebaseFirestore firestore,
    required OrderRepository orderRepository,
  }) : _firestore = firestore,
       _orderRepository = orderRepository;

  /// Update rider online status in users collection
  Future<Result<void>> setOnlineStatus(String uid, bool isOnline) async {
    try {
      await _firestore.collection(FirestorePaths.users).doc(uid).update({
        'isOnline': isOnline,
        'lastStatusChange': FieldValue.serverTimestamp(),
      });
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to update status: $e');
    }
  }

  /// Stream rider online status
  Stream<bool> watchOnlineStatus(String uid) {
    return _firestore
        .collection(FirestorePaths.users)
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? (doc.data()?['isOnline'] == true) : false);
  }

  /// Get rider active delivery (riderAssigned, pickedUp, outForDelivery)
  Future<Result<OrderModel?>> getRiderActiveOrder(String riderId) async {
    try {
      final activeStatuses = {
        OrderStatus.riderAssigned,
        OrderStatus.pickedUp,
        OrderStatus.outForDelivery,
      };

      final snapshot = await _firestore
          .collection(FirestorePaths.orders)
          .where('riderId', isEqualTo: riderId)
          .get();

      final matchingDocs = snapshot.docs
          .map((doc) => OrderModel.fromMap(doc.data(), docId: doc.id))
          .where((order) => activeStatuses.contains(order.status))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      if (matchingDocs.isEmpty) return Result.success(null);
      return Result.success(matchingDocs.first);
    } catch (e) {
      return Result.failure('Failed to fetch active order: $e');
    }
  }

  /// Get rider earnings and stats from delivered orders
  Future<Result<Map<String, dynamic>>> getRiderStats(String riderId) async {
    try {
      final snapshot = await _firestore
          .collection(FirestorePaths.orders)
          .where('riderId', isEqualTo: riderId)
          .get();

      final deliveredDocs = snapshot.docs.where((doc) {
        final status = doc.data()['status'] as String? ?? '';
        return status == OrderStatus.delivered.name ||
            status == OrderStatus.completed.name;
      }).toList();

      double totalEarnings = 0;
      double todayEarnings = 0;
      double weekEarnings = 0;
      double monthEarnings = 0;
      int completedCount = deliveredDocs.length;

      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      final weekStart = todayStart.subtract(Duration(days: now.weekday - 1));
      final monthStart = DateTime(now.year, now.month, 1);

      for (final doc in deliveredDocs) {
        final data = doc.data();
        // Use the immutable riderEarning snapshot
        final fee = (data['riderEarning'] as num?)?.toDouble() ?? 0.0;
        final deliveredAt =
            (data['deliveredAt'] as Timestamp?)?.toDate() ??
            (data['createdAt'] as Timestamp?)?.toDate() ??
            DateTime.now();

        totalEarnings += fee;
        if (deliveredAt.isAfter(todayStart)) todayEarnings += fee;
        if (deliveredAt.isAfter(weekStart)) weekEarnings += fee;
        if (deliveredAt.isAfter(monthStart)) monthEarnings += fee;
      }

      final avgPerDelivery = completedCount > 0
          ? (totalEarnings / completedCount)
          : 0.0;

      // Fetch rider profile for rating, ratingCount and completed deliveries
      final profileDoc = await _firestore.collection('riderProfiles').doc(riderId).get();
      final pData = profileDoc.data() ?? {};
      final rating = (pData['rating'] as num?)?.toDouble() ?? 5.0;
      final ratingCount = (pData['ratingCount'] as num?)?.toInt() ?? 0;
      final lifetimeCompleted = (pData['completedDeliveries'] as num?)?.toInt() ?? completedCount;

      return Result.success({
        'totalEarnings': totalEarnings.round(),
        'todayEarnings': todayEarnings.round(),
        'weekEarnings': weekEarnings.round(),
        'monthEarnings': monthEarnings.round(),
        'completedCount': completedCount,
        'lifetimeCompleted': lifetimeCompleted,
        'avgPerDelivery': avgPerDelivery.round(),
        'rating': rating,
        'ratingCount': ratingCount,
      });
    } catch (e) {
      return Result.failure('Failed to fetch rider stats: $e');
    }
  }

  /// Fetch pending rider applications for Admin Review
  Future<Result<List<Map<String, dynamic>>>> getPendingRiders() async {
    try {
      final snapshot = await _firestore
          .collection('riderProfiles')
          .where('status', isEqualTo: 'submitted')
          .get();

      final profiles = snapshot.docs.map((doc) => doc.data()).toList();
      return Result.success(profiles);
    } catch (e) {
      return Result.failure('Failed to fetch pending riders: $e');
    }
  }

  /// Admin approve or reject a rider
  Future<Result<void>> reviewRiderApplication({
    required String uid,
    required String newStatus,
    String? rejectionReason,
  }) async {
    try {
      final batch = _firestore.batch();
      final profileRef = _firestore.collection('riderProfiles').doc(uid);
      final userRef = _firestore.collection(FirestorePaths.users).doc(uid);

      batch.update(profileRef, {
        'status': newStatus,
        'rejectionReason': rejectionReason,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (newStatus == 'approved') {
        batch.update(userRef, {
          'accountStatus': 'active',
          'verificationStatus': 'approved',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else if (newStatus == 'rejected') {
        batch.update(userRef, {
          'accountStatus': 'rejected',
          'verificationStatus': 'rejected',
          'suspensionReason': rejectionReason,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to review rider: $e');
    }
  }

  /// Complete delivery following Master Prompt Section R7:
  /// For COD, require rider confirmation that payment was collected before completion.
  /// Mark order delivered and payment paid atomically.
  Future<Result<void>> completeDeliveryWithPaymentConfirmation({
    required String orderId,
    required String riderId,
    required bool isCod,
    required bool paymentConfirmed,
  }) async {
    if (isCod && !paymentConfirmed) {
      return Result.failure(
        'You must confirm cash collection before completing COD delivery.',
      );
    }
    return _orderRepository.completeDelivery(orderId, riderId);
  }
}
