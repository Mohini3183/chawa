/// Promotion request status.
enum PromotionStatus {
  draft,
  submitted,
  approved,
  scheduled,
  active,
  ended,
  rejected,
  paused;

  String get displayName {
    switch (this) {
      case PromotionStatus.draft:
        return 'Draft';
      case PromotionStatus.submitted:
        return 'Submitted';
      case PromotionStatus.approved:
        return 'Approved';
      case PromotionStatus.scheduled:
        return 'Scheduled';
      case PromotionStatus.active:
        return 'Active';
      case PromotionStatus.ended:
        return 'Ended';
      case PromotionStatus.rejected:
        return 'Rejected';
      case PromotionStatus.paused:
        return 'Paused';
    }
  }

  static PromotionStatus fromString(String value) {
    return PromotionStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PromotionStatus.draft,
    );
  }
}
