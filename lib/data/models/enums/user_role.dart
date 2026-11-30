/// User roles in the Chawa marketplace.
enum UserRole {
  customer,
  seller,
  rider,
  admin;

  String get displayName {
    switch (this) {
      case UserRole.customer:
        return 'Customer';
      case UserRole.seller:
        return 'Seller';
      case UserRole.rider:
        return 'Rider';
      case UserRole.admin:
        return 'Admin';
    }
  }

  static UserRole fromString(String value) {
    return UserRole.values.firstWhere(
      (e) => e.name == value,
      orElse: () => throw FormatException('Invalid user role: $value'),
    );
  }
}
