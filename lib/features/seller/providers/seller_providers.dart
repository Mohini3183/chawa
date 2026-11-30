import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/seller_verification_model.dart';
import '../../../data/repositories/seller_repository.dart';
import '../../../data/repositories/auth_repository.dart';

/// Provider to fetch the current user's seller verification application
final currentSellerVerificationProvider =
    FutureProvider<SellerVerificationModel?>((ref) async {
      final authRepo = ref.watch(authRepositoryProvider);
      final user = authRepo.currentUser;
      if (user == null) return null;

      final repo = ref.watch(sellerRepositoryProvider);
      final result = await repo.getVerification(user.uid);

      if (result.isFailure) throw result.error!;
      return result.value;
    });

/// Provider to fetch pending verifications for admin review
final pendingVerificationsProvider =
    FutureProvider<List<SellerVerificationModel>>((ref) async {
      final repo = ref.watch(sellerRepositoryProvider);
      final result = await repo.getPendingVerifications();

      if (result.isFailure) throw result.error!;
      return result.value!;
    });
