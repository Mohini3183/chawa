import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:chawa/core/constants/firestore_paths.dart';
import 'package:chawa/data/models/transaction_model.dart';
import 'package:chawa/data/repositories/wallet_repository.dart';

void main() {
  group('Wallet & Financial Ledger Tests', () {
    late FakeFirebaseFirestore fakeFirestore;
    late WalletRepository repository;

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
      repository = WalletRepository(firestore: fakeFirestore);
    });

    test('getWallet creates an empty zero-balance wallet if none exists', () async {
      const userId = 'seller_new_01';
      const role = 'seller';

      // Verify wallet document does not exist yet
      final docBefore = await fakeFirestore.collection(FirestorePaths.wallets).doc(userId).get();
      expect(docBefore.exists, isFalse);

      final result = await repository.getWallet(userId, role);
      expect(result.isSuccess, isTrue);

      final wallet = result.value!;
      expect(wallet.userId, equals(userId));
      expect(wallet.userRole, equals(role));
      expect(wallet.availableBalance, equals(0.0));
      expect(wallet.pendingClearance, equals(0.0));
      expect(wallet.totalEarned, equals(0.0));

      // Verify document was written to Firestore
      final docAfter = await fakeFirestore.collection(FirestorePaths.wallets).doc(userId).get();
      expect(docAfter.exists, isTrue);
      expect(docAfter.data()!['availableBalance'], equals(0.0));
    });

    test('requestWithdrawal deducts available balance, increments pending clearance, and records transaction', () async {
      const walletId = 'seller_withdrawing_01';
      const initialAvailable = 1500.0;
      const initialPending = 200.0;
      const withdrawAmount = 500.0;

      // Seed existing wallet
      await fakeFirestore.collection(FirestorePaths.wallets).doc(walletId).set({
        'userId': walletId,
        'userRole': 'seller',
        'availableBalance': initialAvailable,
        'pendingClearance': initialPending,
        'totalEarned': 3000.0,
        'updatedAt': DateTime.now(),
      });

      final result = await repository.requestWithdrawal(
        walletId,
        withdrawAmount,
        'bKash to 01712-345678',
      );

      expect(result.isSuccess, isTrue);

      // Verify wallet balance invariant: available - 500, pending + 500, total funds preserved
      final walletSnap = await fakeFirestore.collection(FirestorePaths.wallets).doc(walletId).get();
      final data = walletSnap.data()!;
      expect(data['availableBalance'], equals(1000.0));
      expect(data['pendingClearance'], equals(700.0));
      expect(data['availableBalance'] + data['pendingClearance'], equals(initialAvailable + initialPending));

      // Verify pending transaction record created
      final txQuery = await fakeFirestore
          .collection(FirestorePaths.transactions)
          .where('walletId', isEqualTo: walletId)
          .get();

      expect(txQuery.docs.length, equals(1));
      final txData = txQuery.docs.first.data();
      expect(txData['amount'], equals(withdrawAmount));
      expect(txData['type'], equals(TransactionType.withdrawal.name));
      expect(txData['status'], equals(TransactionStatus.pending.name));
      expect(txData['description'], contains('bKash to 01712-345678'));
    });

    test('requestWithdrawal fails when available balance is insufficient', () async {
      const walletId = 'seller_broke_01';

      await fakeFirestore.collection(FirestorePaths.wallets).doc(walletId).set({
        'userId': walletId,
        'userRole': 'seller',
        'availableBalance': 100.0,
        'pendingClearance': 0.0,
        'totalEarned': 100.0,
        'updatedAt': DateTime.now(),
      });

      // Attempt to withdraw more than available
      final result = await repository.requestWithdrawal(
        walletId,
        500.0,
        'Nagad to 01812-345678',
      );

      expect(result.isFailure, isTrue);
      expect(result.error, contains('Insufficient available balance'));

      // Verify wallet balance remained untouched
      final walletSnap = await fakeFirestore.collection(FirestorePaths.wallets).doc(walletId).get();
      expect(walletSnap.data()!['availableBalance'], equals(100.0));
    });
  });
}
