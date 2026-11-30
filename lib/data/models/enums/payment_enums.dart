/// Payment methods supported by Chawa.
enum PaymentMethod {
  cod,
  mobileBanking,
  onlineGateway;

  String get displayName {
    switch (this) {
      case PaymentMethod.cod:
        return 'Cash on Delivery';
      case PaymentMethod.mobileBanking:
        return 'Mobile Banking';
      case PaymentMethod.onlineGateway:
        return 'Online Payment';
    }
  }

  String get shortName {
    switch (this) {
      case PaymentMethod.cod:
        return 'COD';
      case PaymentMethod.mobileBanking:
        return 'Mobile Banking';
      case PaymentMethod.onlineGateway:
        return 'Online';
    }
  }

  static PaymentMethod fromString(String value) {
    if (value == 'digital') return PaymentMethod.onlineGateway;
    return PaymentMethod.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PaymentMethod.cod,
    );
  }
}

/// Payment verification status.
enum PaymentStatus {
  unpaid,
  pendingVerification,
  // Real payment statuses: only settable by trusted Worker/Admin
  paid,
  failed,
  // Mock payment statuses: explicitly labelled so admins can distinguish demo from real
  mockPaid,
  mockFailed;

  String get displayName {
    switch (this) {
      case PaymentStatus.unpaid:
        return 'Unpaid';
      case PaymentStatus.pendingVerification:
        return 'Pending Verification';
      case PaymentStatus.paid:
        return 'Paid';
      case PaymentStatus.failed:
        return 'Failed';
      case PaymentStatus.mockPaid:
        return 'Paid (Digital)';
      case PaymentStatus.mockFailed:
        return 'Payment Failed';
    }
  }

  bool get isSettled => this == PaymentStatus.paid || this == PaymentStatus.mockPaid;

  // Whether this status was produced by the mock gateway
  bool get isMock => this == PaymentStatus.mockPaid || this == PaymentStatus.mockFailed;

  static PaymentStatus fromString(String value) {
    if (value == 'pending') return PaymentStatus.pendingVerification;
    return PaymentStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PaymentStatus.unpaid,
    );
  }
}
