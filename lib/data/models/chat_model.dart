import 'package:cloud_firestore/cloud_firestore.dart';

class ChatThreadModel {
  final String id;
  final List<String> participantIds;
  final Map<String, dynamic> participantDetails;
  final String lastMessage;
  final String lastSenderId;
  final String lastMessageType;
  final String contextType; // 'general', 'product_inquiry', 'order_delivery'
  final String? contextId; // e.g. orderId or productId
  final Map<String, dynamic>? contextMetadata;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String status;

  const ChatThreadModel({
    required this.id,
    required this.participantIds,
    required this.participantDetails,
    required this.lastMessage,
    required this.lastSenderId,
    this.lastMessageType = 'text',
    this.contextType = 'general',
    this.contextId,
    this.contextMetadata,
    required this.createdAt,
    required this.updatedAt,
    this.status = 'active',
  });

  Map<String, dynamic> toMap() {
    return {
      'participantIds': participantIds,
      'participantDetails': participantDetails,
      'lastMessage': lastMessage,
      'lastSenderId': lastSenderId,
      'lastMessageType': lastMessageType,
      'contextType': contextType,
      'contextId': contextId,
      'contextMetadata': contextMetadata,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'status': status,
    };
  }

  factory ChatThreadModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    return ChatThreadModel(
      id: docId ?? map['id'] as String? ?? '',
      participantIds: List<String>.from(map['participantIds'] ?? []),
      participantDetails: Map<String, dynamic>.from(
        map['participantDetails'] ?? {},
      ),
      lastMessage: map['lastMessage'] as String? ?? '',
      lastSenderId: map['lastSenderId'] as String? ?? '',
      lastMessageType: map['lastMessageType'] as String? ?? 'text',
      contextType: map['contextType'] as String? ?? 'general',
      contextId: map['contextId'] as String?,
      contextMetadata: map['contextMetadata'] != null
          ? Map<String, dynamic>.from(map['contextMetadata'] as Map)
          : null,
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
      status: map['status'] as String? ?? 'active',
    );
  }

  String getOtherParticipantId(String? myUid) {
    return participantIds.firstWhere((id) => id != myUid, orElse: () => '');
  }

  Map<String, dynamic> getOtherParticipantDetails(String? myUid) {
    final otherId = getOtherParticipantId(myUid);
    final details = participantDetails[otherId];
    if (details is Map) {
      return Map<String, dynamic>.from(details);
    }
    return {};
  }

  String getOtherParticipantName(String? myUid) {
    final details = getOtherParticipantDetails(myUid);
    return details['name'] as String? ?? 'User';
  }

  String getOtherParticipantRole(String? myUid) {
    final details = getOtherParticipantDetails(myUid);
    return details['role'] as String? ?? '';
  }

  String getOtherParticipantPhone(String? myUid) {
    final details = getOtherParticipantDetails(myUid);
    return details['phone'] as String? ?? '';
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}

class ChatMessageModel {
  final String id;
  final String threadId;
  final String senderId;
  final String senderName;
  final String senderRole; // 'customer', 'seller', 'rider', 'admin'
  final String text;
  final String? imageUrl;
  final String messageType; // 'text', 'image', 'product', 'order'
  final Map<String, dynamic>? productMetadata;
  final Map<String, dynamic>? orderMetadata;
  final DateTime createdAt;

  const ChatMessageModel({
    required this.id,
    required this.threadId,
    required this.senderId,
    this.senderName = '',
    this.senderRole = 'customer',
    required this.text,
    this.imageUrl,
    this.messageType = 'text',
    this.productMetadata,
    this.orderMetadata,
    required this.createdAt,
  });

  bool get isImage => messageType == 'image' || (imageUrl != null && imageUrl!.isNotEmpty);
  bool get isProduct => messageType == 'product' && productMetadata != null;
  bool get isOrder => messageType == 'order' && orderMetadata != null;

  Map<String, dynamic> toMap() {
    return {
      'threadId': threadId,
      'senderId': senderId,
      'senderName': senderName,
      'senderRole': senderRole,
      'text': text,
      'imageUrl': imageUrl,
      'messageType': messageType,
      'productMetadata': productMetadata,
      'orderMetadata': orderMetadata,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  factory ChatMessageModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    return ChatMessageModel(
      id: docId ?? map['id'] as String? ?? '',
      threadId: map['threadId'] as String? ?? '',
      senderId: map['senderId'] as String? ?? '',
      senderName: map['senderName'] as String? ?? '',
      senderRole: map['senderRole'] as String? ?? 'customer',
      text: map['text'] as String? ?? '',
      imageUrl: map['imageUrl'] as String?,
      messageType: map['messageType'] as String? ?? (map['imageUrl'] != null ? 'image' : 'text'),
      productMetadata: map['productMetadata'] != null
          ? Map<String, dynamic>.from(map['productMetadata'] as Map)
          : null,
      orderMetadata: map['orderMetadata'] != null
          ? Map<String, dynamic>.from(map['orderMetadata'] as Map)
          : null,
      createdAt: _parseTimestamp(map['createdAt']),
    );
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}


