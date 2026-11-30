/// Shop status values.
enum ShopStatus {
  draft,
  active,
  suspended,
  closed,
  deleted;

  String get displayName {
    switch (this) {
      case ShopStatus.draft:
        return 'Draft';
      case ShopStatus.active:
        return 'Active';
      case ShopStatus.suspended:
        return 'Suspended';
      case ShopStatus.closed:
        return 'Closed';
      case ShopStatus.deleted:
        return 'Deleted';
    }
  }

  bool get isPubliclyVisible =>
      this == ShopStatus.active || this == ShopStatus.closed;

  static ShopStatus fromString(String value) {
    return ShopStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ShopStatus.draft,
    );
  }
}

/// Product status values.
enum ProductStatus {
  draft,
  active,
  inactive,
  removed,
  deleted;

  String get displayName {
    switch (this) {
      case ProductStatus.draft:
        return 'Draft';
      case ProductStatus.active:
        return 'Active';
      case ProductStatus.inactive:
        return 'Inactive';
      case ProductStatus.removed:
        return 'Removed';
      case ProductStatus.deleted:
        return 'Deleted';
    }
  }

  bool get isPubliclyVisible => this == ProductStatus.active;

  static ProductStatus fromString(String value) {
    return ProductStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ProductStatus.draft,
    );
  }
}

/// Video status values.
enum VideoStatus {
  draft,
  published,
  hidden,
  removed,
  deleted;

  String get displayName {
    switch (this) {
      case VideoStatus.draft:
        return 'Draft';
      case VideoStatus.published:
        return 'Published';
      case VideoStatus.hidden:
        return 'Hidden';
      case VideoStatus.removed:
        return 'Removed';
      case VideoStatus.deleted:
        return 'Deleted';
    }
  }

  bool get isPubliclyVisible => this == VideoStatus.published;

  static VideoStatus fromString(String value) {
    return VideoStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => VideoStatus.draft,
    );
  }
}

/// Media asset status.
enum MediaAssetStatus {
  active,
  pendingDelete,
  deleted,
  failedDelete;

  static MediaAssetStatus fromString(String value) {
    return MediaAssetStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MediaAssetStatus.active,
    );
  }
}

/// Conversation type.
enum ConversationType {
  shop,
  order;

  static ConversationType fromString(String value) {
    return ConversationType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ConversationType.shop,
    );
  }
}

/// Message type in conversations.
enum MessageType {
  text,
  image,
  system;

  static MessageType fromString(String value) {
    return MessageType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MessageType.text,
    );
  }
}

/// Notification types.
enum NotificationType {
  orderPlaced,
  orderAccepted,
  orderRejected,
  orderPacked,
  orderReady,
  riderAssigned,
  orderPickedUp,
  outForDelivery,
  orderDelivered,
  paymentVerified,
  paymentFailed,
  newMessage,
  promotion,
  systemAnnouncement,
  complaintUpdate,
  verificationUpdate,
  productModeration,
  videoModeration;

  static NotificationType fromString(String value) {
    return NotificationType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => NotificationType.systemAnnouncement,
    );
  }
}

/// Support ticket status.
enum TicketStatus {
  open,
  inProgress,
  waitingForUser,
  resolved,
  closed;

  String get displayName {
    switch (this) {
      case TicketStatus.open:
        return 'Open';
      case TicketStatus.inProgress:
        return 'In Progress';
      case TicketStatus.waitingForUser:
        return 'Waiting for Response';
      case TicketStatus.resolved:
        return 'Resolved';
      case TicketStatus.closed:
        return 'Closed';
    }
  }

  static TicketStatus fromString(String value) {
    return TicketStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TicketStatus.open,
    );
  }
}
