import 'package:flutter_test/flutter_test.dart';
import 'package:chawa/data/models/ai_chat_message.dart';
import 'package:chawa/data/models/product_model.dart';
import 'package:chawa/data/models/enums/shop_status.dart';

void main() {
  group('AiChatMessage Model Tests', () {
    test('creates AiChatMessage with user and assistant roles', () {
      final userMsg = AiChatMessage(
        id: 'msg-1',
        role: AiChatRole.user,
        text: 'কম দামে ভালো হেডফোন দেখান',
      );

      expect(userMsg.id, 'msg-1');
      expect(userMsg.role, AiChatRole.user);
      expect(userMsg.text, 'কম দামে ভালো হেডফোন দেখান');
      expect(userMsg.products, isEmpty);
      expect(userMsg.suggestedFollowUps, isEmpty);
    });

    test('serializes to and from Map/JSON properly', () {
      final now = DateTime.now();
      final product = ProductModel(
        id: 'p1',
        sellerUid: 's1',
        shopId: 'shop1',
        name: 'Wireless Earbuds',
        nameLower: 'wireless earbuds',
        categoryId: 'Electronics',
        description: 'Noise cancelling earbuds',
        price: 2500,
        finalPrice: 2200,
        stockQuantity: 10,
        status: ProductStatus.active,
        imageAssetIds: ['https://example.com/earbuds.jpg'],
        isPublic: true,
        createdAt: now,
        updatedAt: now,
      );

      final msg = AiChatMessage(
        id: 'msg-2',
        role: AiChatRole.assistant,
        text: 'এখানে কিছু সেরা ইয়ারবাড রয়েছে:',
        products: [product],
        suggestedFollowUps: ['অন্য কালার আছে?', 'ওয়ারেন্টি কতদিনের?'],
        createdAt: now,
      );

      final map = msg.toMap();
      expect(map['id'], 'msg-2');
      expect(map['role'], 'assistant');
      expect(map['text'], 'এখানে কিছু সেরা ইয়ারবাড রয়েছে:');
      expect(map['suggestedFollowUps'], hasLength(2));
      expect(map['products'], hasLength(1));

      final restored = AiChatMessage.fromMap(map);
      expect(restored.id, 'msg-2');
      expect(restored.role, AiChatRole.assistant);
      expect(restored.text, msg.text);
      expect(restored.suggestedFollowUps, ['অন্য কালার আছে?', 'ওয়ারেন্টি কতদিনের?']);
      expect(restored.products, hasLength(1));
      expect(restored.products.first.name, 'Wireless Earbuds');
      expect(restored.products.first.price, 2500);
    });

    test('copyWith works correctly', () {
      final msg = AiChatMessage(
        id: 'msg-3',
        role: AiChatRole.user,
        text: 'Initial text',
      );

      final updated = msg.copyWith(
        text: 'Updated text',
        suggestedFollowUps: ['Follow-up 1'],
      );

      expect(updated.id, 'msg-3');
      expect(updated.text, 'Updated text');
      expect(updated.suggestedFollowUps, ['Follow-up 1']);
    });
  });

  group('AiChatSession Model Tests', () {
    test('creates and serializes AiChatSession', () {
      final session = AiChatSession(
        id: 'session-123',
        title: 'Looking for Panjabi',
      );

      expect(session.id, 'session-123');
      expect(session.title, 'Looking for Panjabi');

      final map = session.toMap();
      expect(map['id'], 'session-123');
      expect(map['title'], 'Looking for Panjabi');

      final restored = AiChatSession.fromMap(map);
      expect(restored.id, 'session-123');
      expect(restored.title, 'Looking for Panjabi');
    });
  });
}
