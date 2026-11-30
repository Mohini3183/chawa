import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/wallet_model.dart';
import '../models/transaction_model.dart';
import '../../core/utils/result.dart';
import '../../core/constants/firestore_paths.dart';

final walletRepositoryProvider = Provider((ref) => WalletRepository());

class WalletRepository {
  final FirebaseFirestore _firestore;

  WalletRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Get the wallet for a user (creates one if it doesn't exist)
  Future<Result<WalletModel>> getWallet(String userId, String userRole) async {
    try {
      final docRef = _firestore.collection(FirestorePaths.wallets).doc(userId);
      final doc = await docRef.get();

      if (!doc.exists) {
        // Create an empty wallet
        final emptyWallet = WalletModel.empty(userId, userRole);
        await docRef.set(emptyWallet.toMap());
        return Result.success(emptyWallet);
      }

      return Result.success(WalletModel.fromMap(doc.data()!, doc.id));
    } catch (e) {
      return Result.failure('Failed to fetch wallet: $e');
    }
  }

  /// Stream transactions for a specific wallet
  Stream<List<TransactionModel>> streamTransactions(String walletId) {
    return _firestore
        .collection(FirestorePaths.transactions)
        .where('walletId', isEqualTo: walletId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => TransactionModel.fromMap(doc.data(), doc.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Request a withdrawal from the available balance
  Future<Result<void>> requestWithdrawal(String walletId, double amount, String details) async {
    try {
      // Use a transaction to safely deduct balance and create withdrawal request
      await _firestore.runTransaction((transaction) async {
        final walletRef = _firestore.collection(FirestorePaths.wallets).doc(walletId);
        final walletSnapshot = await transaction.get(walletRef);
        
        if (!walletSnapshot.exists) {
          throw Exception('Wallet not found');
        }

        final wallet = WalletModel.fromMap(walletSnapshot.data()!, walletSnapshot.id);

        if (wallet.availableBalance < amount) {
          throw Exception('Insufficient available balance');
        }

        // Deduct from available, add to pending clearance
        transaction.update(walletRef, {
          'availableBalance': FieldValue.increment(-amount),
          'pendingClearance': FieldValue.increment(amount),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Create transaction record
        final txRef = _firestore.collection(FirestorePaths.transactions).doc();
        transaction.set(txRef, {
          'walletId': walletId,
          'amount': amount,
          'type': TransactionType.withdrawal.name,
          'status': TransactionStatus.pending.name,
          'description': 'Withdrawal request: $details',
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

      return Result.success(null);
    } catch (e) {
      return Result.failure('Withdrawal failed: $e');
    }
  }
}
