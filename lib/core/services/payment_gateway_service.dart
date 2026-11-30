import 'package:flutter/foundation.dart';

/// Result of a payment gateway operation.
class PaymentResult {
  final bool success;
  final String? providerTransactionId;
  final String? paymentProvider;
  final String? errorMessage;
  final Map<String, dynamic> metadata;

  const PaymentResult({
    required this.success,
    this.providerTransactionId,
    this.paymentProvider,
    this.errorMessage,
    this.metadata = const {},
  });
}

/// Abstract interface for payment gateway integration.
/// Swap the concrete implementation (MockPaymentGatewayService, SslCommerzService, etc.)
/// without changing any calling code.
abstract class PaymentGatewayService {
  /// Process a payment for the given order.
  ///
  /// [orderId]     The Firestore order document ID.
  /// [amount]      The total amount to charge in BDT.
  /// [description] Short description shown to the payer.
  ///
  /// Returns a [PaymentResult]: never throws. All exceptions are caught internally
  /// and returned as [PaymentResult.success == false].
  Future<PaymentResult> processPayment({
    required String orderId,
    required double amount,
    required String description,
  });

  /// Whether the gateway is configured and ready (credentials present, etc.).
  bool get isConfigured;

  /// Human-readable name of the provider (for UI and data attribution).
  String get providerName;
}

/// Riverpod-injectable factory for the active payment gateway implementation.
/// Replace [MockPaymentGatewayService] with a real provider here when credentials arrive.
///
/// NOTE: This is intentionally NOT a Provider so that callers use
/// [paymentGatewayServiceProvider] from mock_payment_gateway_service.dart to keep
/// the seam clean.
@visibleForTesting
PaymentGatewayService buildDefaultPaymentGateway() {
  throw UnimplementedError(
    'Import mock_payment_gateway_service.dart and use paymentGatewayServiceProvider.',
  );
}
