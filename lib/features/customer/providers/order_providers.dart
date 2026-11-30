import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/order_model.dart';
import '../../../data/repositories/order_repository.dart';
import '../../../data/repositories/auth_repository.dart';

// Provider to get active orders for the logged-in customer
final activeOrdersProvider =
    FutureProvider.autoDispose<List<OrderModel>>((ref) async {
  final authRepo = ref.watch(authRepositoryProvider);
  final user = authRepo.currentUser;
  if (user == null || user.isAnonymous) return [];

  final repo = ref.watch(orderRepositoryProvider);
  final result = await repo.getCustomerActiveOrders(user.uid);

  if (result.isFailure) throw result.error!;
  return result.value!.data;
});

final completedOrdersProvider =
    FutureProvider.autoDispose<List<OrderModel>>((ref) async {
  final authRepo = ref.watch(authRepositoryProvider);
  final user = authRepo.currentUser;
  if (user == null || user.isAnonymous) return [];

  final repo = ref.watch(orderRepositoryProvider);
  final result = await repo.getCustomerCompletedOrders(user.uid);

  if (result.isFailure) throw result.error!;
  return result.value!.data;
});

final cancelledOrdersProvider =
    FutureProvider.autoDispose<List<OrderModel>>((ref) async {
  final authRepo = ref.watch(authRepositoryProvider);
  final user = authRepo.currentUser;
  if (user == null || user.isAnonymous) return [];

  final repo = ref.watch(orderRepositoryProvider);
  final result = await repo.getCustomerCancelledOrders(user.uid);

  if (result.isFailure) throw result.error!;
  return result.value!.data;
});
