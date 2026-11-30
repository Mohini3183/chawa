/// Order status following the canonical state machine.
///
/// Allowed transitions:
/// - Customer: create `placed`; confirm `delivered -> completed`
/// - Seller: `placed -> accepted | rejected`; `accepted -> packed`; `packed -> readyForPickup`
/// - Rider: `riderAssigned -> pickedUp`; `pickedUp -> outForDelivery`; `outForDelivery -> delivered`
/// - Admin: exceptional `adminCancelled` with reason
enum OrderStatus {
  placed,
  accepted,
  rejected,
  packed,
  readyForPickup,
  riderAssigned,
  pickedUp,
  outForDelivery,
  delivered,
  completed,
  adminCancelled,
  cancelled;

  String get displayName {
    switch (this) {
      case OrderStatus.placed:
        return 'Order Placed';
      case OrderStatus.accepted:
        return 'Accepted';
      case OrderStatus.rejected:
        return 'Rejected';
      case OrderStatus.packed:
        return 'Packed';
      case OrderStatus.readyForPickup:
        return 'Ready for Pickup';
      case OrderStatus.riderAssigned:
        return 'Rider Assigned';
      case OrderStatus.pickedUp:
        return 'Picked Up';
      case OrderStatus.outForDelivery:
        return 'Out for Delivery';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.completed:
        return 'Completed';
      case OrderStatus.adminCancelled:
        return 'Cancelled by Admin';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  bool get isActive => [
    OrderStatus.placed,
    OrderStatus.accepted,
    OrderStatus.packed,
    OrderStatus.readyForPickup,
    OrderStatus.riderAssigned,
    OrderStatus.pickedUp,
    OrderStatus.outForDelivery,
    OrderStatus.delivered,
  ].contains(this);

  bool get isTerminal => [
    OrderStatus.completed,
    OrderStatus.rejected,
    OrderStatus.adminCancelled,
    OrderStatus.cancelled,
  ].contains(this);

  /// Returns the valid next statuses for a given role.
  List<OrderStatus> validNextStatuses(String role) {
    switch (role) {
      case 'seller':
        switch (this) {
          case OrderStatus.placed:
            return [OrderStatus.accepted, OrderStatus.rejected];
          case OrderStatus.accepted:
            return [OrderStatus.packed];
          case OrderStatus.packed:
            return [OrderStatus.readyForPickup];
          default:
            return [];
        }
      case 'rider':
        switch (this) {
          case OrderStatus.riderAssigned:
            return [OrderStatus.pickedUp];
          case OrderStatus.pickedUp:
            return [OrderStatus.outForDelivery];
          case OrderStatus.outForDelivery:
            return [OrderStatus.delivered];
          default:
            return [];
        }
      case 'customer':
        switch (this) {
          case OrderStatus.placed:
            return [OrderStatus.cancelled];
          case OrderStatus.delivered:
            return [OrderStatus.completed];
          default:
            return [];
        }
      case 'admin':
        if (!isTerminal) return [OrderStatus.adminCancelled];
        return [];
      default:
        return [];
    }
  }

  int get timelineIndex {
    switch (this) {
      case OrderStatus.placed:
        return 0;
      case OrderStatus.accepted:
        return 1;
      case OrderStatus.packed:
        return 2;
      case OrderStatus.readyForPickup:
        return 3;
      case OrderStatus.riderAssigned:
        return 4;
      case OrderStatus.pickedUp:
        return 5;
      case OrderStatus.outForDelivery:
        return 6;
      case OrderStatus.delivered:
        return 7;
      case OrderStatus.completed:
        return 8;
      case OrderStatus.rejected:
        return -1;
      case OrderStatus.adminCancelled:
      case OrderStatus.cancelled:
        return -2;
    }
  }

  static OrderStatus fromString(String value) {
    if (value == 'assigned') return OrderStatus.riderAssigned;
    if (value == 'cancelled') return OrderStatus.cancelled;
    return OrderStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => throw FormatException('Invalid order status: $value'),
    );
  }
}
