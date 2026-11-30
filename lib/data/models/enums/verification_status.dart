/// Seller verification application status.
///
/// State machine:
/// draft -> submitted -> underReview -> moreInfoRequired -> submitted
/// underReview -> groundVerificationRequired -> scheduled -> completed
/// underReview/completed -> approved | rejected
enum VerificationStatus {
  draft,
  submitted,
  underReview,
  moreInfoRequired,
  groundVerificationRequired,
  groundVerificationScheduled,
  groundVerificationCompleted,
  approved,
  rejected;

  String get displayName {
    switch (this) {
      case VerificationStatus.draft:
        return 'Draft';
      case VerificationStatus.submitted:
        return 'Submitted';
      case VerificationStatus.underReview:
        return 'Under Review';
      case VerificationStatus.moreInfoRequired:
        return 'More Info Required';
      case VerificationStatus.groundVerificationRequired:
        return 'Ground Verification Required';
      case VerificationStatus.groundVerificationScheduled:
        return 'Verification Scheduled';
      case VerificationStatus.groundVerificationCompleted:
        return 'Verification Completed';
      case VerificationStatus.approved:
        return 'Approved';
      case VerificationStatus.rejected:
        return 'Rejected';
    }
  }

  bool get isPending => [
    VerificationStatus.submitted,
    VerificationStatus.underReview,
    VerificationStatus.groundVerificationRequired,
    VerificationStatus.groundVerificationScheduled,
    VerificationStatus.groundVerificationCompleted,
  ].contains(this);

  bool get canEdit => [
    VerificationStatus.draft,
    VerificationStatus.moreInfoRequired,
    VerificationStatus.rejected,
  ].contains(this);

  bool get isApproved => this == VerificationStatus.approved;

  int get timelineIndex {
    switch (this) {
      case VerificationStatus.draft:
        return 0;
      case VerificationStatus.submitted:
        return 1;
      case VerificationStatus.underReview:
        return 2;
      case VerificationStatus.moreInfoRequired:
        return 2;
      case VerificationStatus.groundVerificationRequired:
        return 3;
      case VerificationStatus.groundVerificationScheduled:
        return 3;
      case VerificationStatus.groundVerificationCompleted:
        return 4;
      case VerificationStatus.approved:
        return 5;
      case VerificationStatus.rejected:
        return -1;
    }
  }

  static VerificationStatus fromString(String value) {
    return VerificationStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => VerificationStatus.draft,
    );
  }
}
