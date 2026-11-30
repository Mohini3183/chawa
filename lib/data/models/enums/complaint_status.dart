/// Complaint/report status.
enum ComplaintStatus {
  open,
  underReview,
  waitingForUser,
  resolved,
  rejected;

  String get displayName {
    switch (this) {
      case ComplaintStatus.open:
        return 'Open';
      case ComplaintStatus.underReview:
        return 'Under Review';
      case ComplaintStatus.waitingForUser:
        return 'Waiting for Response';
      case ComplaintStatus.resolved:
        return 'Resolved';
      case ComplaintStatus.rejected:
        return 'Rejected';
    }
  }

  bool get isActive => [
    ComplaintStatus.open,
    ComplaintStatus.underReview,
    ComplaintStatus.waitingForUser,
  ].contains(this);

  static ComplaintStatus fromString(String value) {
    return ComplaintStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ComplaintStatus.open,
    );
  }
}
