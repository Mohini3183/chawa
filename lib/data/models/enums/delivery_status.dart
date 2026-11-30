/// Delivery request status.
enum DeliveryStatus {
  open,
  assigned,
  pickedUp,
  delivered,
  cancelled,
  reassigned;

  String get displayName {
    switch (this) {
      case DeliveryStatus.open:
        return 'Open';
      case DeliveryStatus.assigned:
        return 'Assigned';
      case DeliveryStatus.pickedUp:
        return 'Picked Up';
      case DeliveryStatus.delivered:
        return 'Delivered';
      case DeliveryStatus.cancelled:
        return 'Cancelled';
      case DeliveryStatus.reassigned:
        return 'Reassigned';
    }
  }

  bool get isActive =>
      [DeliveryStatus.assigned, DeliveryStatus.pickedUp].contains(this);

  static DeliveryStatus fromString(String value) {
    return DeliveryStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => DeliveryStatus.open,
    );
  }
}
