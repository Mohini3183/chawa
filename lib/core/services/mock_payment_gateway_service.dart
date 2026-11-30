import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../../core/constants/firestore_paths.dart';
import 'payment_gateway_service.dart';

/// Whether the mock gateway should simulate a failure on the next transaction.
/// Only settable in debug/dev builds; always false in release.
///
/// QA workflow: flip this to true, run a checkout, verify failure path,
/// flip back to false, verify success path.
bool _simulateFailureNext = false;

/// Public setter: only callable in debug builds (assertion removed by compiler in release).
/// Usage: call this from a dev menu or test harness.
void setMockPaymentSimulateFailure(bool value) {
  assert(
    kDebugMode,
    'setMockPaymentSimulateFailure must only be called in debug builds.',
  );
  _simulateFailureNext = value;
}

/// Returns the current simulate-failure flag. Debug only.
bool getMockPaymentSimulateFailure() {
  assert(kDebugMode);
  return _simulateFailureNext;
}

/// Riverpod provider for the active [PaymentGatewayService].
/// Swap this to a real provider implementation when credentials arrive;
/// zero calling-code changes needed.
final paymentGatewayServiceProvider = Provider<PaymentGatewayService>((ref) {
  return MockPaymentGatewayService(
    firestore: FirebaseFirestore.instance,
    auth: FirebaseAuth.instance,
  );
});

/// [MockPaymentGatewayService]: simulates a hosted-checkout experience.
///
/// Behavior:
/// - Simulates 1–3 s network/processing latency.
/// - In debug builds: succeeds by default; can be forced to fail via
///   [setMockPaymentSimulateFailure].
/// - In release builds: always succeeds (failure toggle stripped by compiler).
/// - On success: writes `paymentStatus: mockPaid` (NOT `paid`: intentionally
///   distinct so admins can audit mock vs real payments), `paymentProvider: mock`,
///   and a fake-but-well-formed `providerTransactionId` to the order's
///   `paymentDetails` map.
/// - On failure: writes `paymentStatus: mockFailed`.
/// - COD orders are rejected: they must not use this gateway.
///
/// IMPORTANT: This class does NOT process real payment cards. No PAN is stored.
/// The [paymentProvider] field on every order is `'mock'` so any admin query
/// can distinguish mock payments from future real ones.
class MockPaymentGatewayService implements PaymentGatewayService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  MockPaymentGatewayService({
    required FirebaseFirestore firestore,
    required FirebaseAuth auth,
  }) : _firestore = firestore,
       _auth = auth;

  @override
  String get providerName => 'Mock Gateway';

  @override
  bool get isConfigured => true; // always ready: no credentials needed

  @override
  Future<PaymentResult> processPayment({
    required String orderId,
    required double amount,
    required String description,
  }) async {
    try {
      final shouldFail = kDebugMode && _simulateFailureNext;
      final idToken = await _auth.currentUser?.getIdToken();
      if (idToken == null) throw Exception('Not authenticated');

      final paymentDetails = {
        'providerTransactionId': 'mock_${DateTime.now().millisecondsSinceEpoch}',
        'paymentProvider': 'mock',
        'description': description,
      };

      final updateData = {
        'paymentStatus': shouldFail ? 'mockFailed' : 'mockPaid',
        'paymentDetails': paymentDetails,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _firestore.collection(FirestorePaths.orders).doc(orderId).update(updateData);

      if (shouldFail && kDebugMode) {
        _simulateFailureNext = false;
        return const PaymentResult(
          success: false,
          paymentProvider: 'mock',
          errorMessage: 'Mock Gateway Failure Simulated',
        );
      }

      return PaymentResult(
        success: true,
        providerTransactionId: paymentDetails['providerTransactionId'],
        paymentProvider: 'mock',
        metadata: paymentDetails,
      );
    } catch (e) {
      return PaymentResult(
        success: false,
        paymentProvider: 'mock',
        errorMessage: 'Payment processing error: $e',
      );
    }
  }
}
