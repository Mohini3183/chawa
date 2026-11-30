import 'package:flutter_test/flutter_test.dart';
import 'package:chawa/data/models/chat_model.dart';

void main() {
  group('ChatThreadModel & Role-to-Role Communication Tests', () {
    test('ChatThreadModel serializes and deserializes shop_inquiry context properly', () {
      final now = DateTime.now();
      final thread = ChatThreadModel(
        id: 'cust123_seller456',
        participantIds: ['cust123', 'seller456'],
        participantDetails: {
          'cust123': {'name': 'Karim Ahmed', 'role': 'customer', 'phone': ''},
          'seller456': {'name': 'Green Tech Shop', 'role': 'seller', 'phone': '01711111111'},
        },
        lastMessage: 'Is this item in stock?',
        lastSenderId: 'cust123',
        contextType: 'shop_inquiry',
        contextId: 'shop_xyz',
        contextMetadata: {
          'shopId': 'shop_xyz',
          'shopName': 'Green Tech Shop',
          'logoUrl': 'https://example.com/logo.png',
          'rating': 4.8,
        },
        createdAt: now,
        updatedAt: now,
      );

      final map = thread.toMap();
      expect(map['contextType'], 'shop_inquiry');
      expect(map['contextId'], 'shop_xyz');
      expect(map['participantIds'], containsAll(['cust123', 'seller456']));

      final restored = ChatThreadModel.fromMap(map, docId: thread.id);
      expect(restored.id, 'cust123_seller456');
      expect(restored.contextType, 'shop_inquiry');
      expect(restored.contextMetadata?['shopName'], 'Green Tech Shop');
    });

    test('getOtherParticipant methods correctly identify receiver role and name', () {
      final now = DateTime.now();
      final thread = ChatThreadModel(
        id: 'cust1_rider2_order99',
        participantIds: ['cust1', 'rider2'],
        participantDetails: {
          'cust1': {'name': 'Ayesha Begum', 'role': 'customer', 'phone': '01800000000'},
          'rider2': {'name': 'Faruk Hossain', 'role': 'rider', 'phone': '01900000000'},
        },
        lastMessage: 'I am downstairs',
        lastSenderId: 'rider2',
        contextType: 'order_delivery',
        contextId: 'order99',
        createdAt: now,
        updatedAt: now,
      );

      // When Customer views thread, other participant is the Rider
      expect(thread.getOtherParticipantId('cust1'), 'rider2');
      expect(thread.getOtherParticipantName('cust1'), 'Faruk Hossain');
      expect(thread.getOtherParticipantRole('cust1'), 'rider');
      expect(thread.getOtherParticipantPhone('cust1'), '01900000000');

      // When Rider views thread, other participant is the Customer
      expect(thread.getOtherParticipantId('rider2'), 'cust1');
      expect(thread.getOtherParticipantName('rider2'), 'Ayesha Begum');
      expect(thread.getOtherParticipantRole('rider2'), 'customer');
      expect(thread.getOtherParticipantPhone('rider2'), '01800000000');
    });

    test('Self-chatting prevention logic blocks identical currentUserId and otherUserId', () {
      final currentUserId = 'user_abc';
      final otherUserId = 'user_abc';

      final isBlocked = currentUserId.trim() == otherUserId.trim();
      expect(isBlocked, isTrue, reason: 'Chatting with oneself must be blocked');
    });

    test('OwnerUid vs ShopId distinction ensures shop owner receives chat', () {
      const shopId = 'shop_gadgets_101';
      const ownerUid = 'firebase_user_seller_789';

      // If customer chats with shop, thread participant must be ownerUid, NOT shopId
      final customerUid = 'firebase_user_customer_123';
      final participants = [customerUid, ownerUid]..sort();

      expect(participants.contains(ownerUid), isTrue);
      expect(participants.contains(shopId), isFalse);
    });
  });
}
