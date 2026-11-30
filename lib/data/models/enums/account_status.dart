/// Account status for all user types.
enum AccountStatus {
  active,
  pending,
  suspended,
  disabled,
  deleted;

  String get displayName {
    switch (this) {
      case AccountStatus.active:
        return 'Active';
      case AccountStatus.pending:
        return 'Pending';
      case AccountStatus.suspended:
        return 'Suspended';
      case AccountStatus.disabled:
        return 'Disabled';
      case AccountStatus.deleted:
        return 'Deleted';
    }
  }

  bool get canPerformActions => this == AccountStatus.active;

  static AccountStatus fromString(String value) {
    return AccountStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AccountStatus.pending,
    );
  }
}
