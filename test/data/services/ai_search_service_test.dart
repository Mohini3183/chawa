import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:chawa/data/services/ai_search_service.dart';
import 'package:chawa/data/models/ai_chat_message.dart';
import 'package:chawa/data/models/product_model.dart';
import 'package:chawa/data/models/enums/shop_status.dart';
import 'package:chawa/data/repositories/search_repository.dart';
import 'package:chawa/core/utils/result.dart';

class FakeSearchRepository implements SearchRepository {
  final List<ProductModel> catalog;

  FakeSearchRepository(this.catalog);

  @override
  Future<Result<List<ProductModel>>> searchProducts(
    String query, {
    int limit = 20,
    double? minPrice,
    double? maxPrice,
    String? sortBy,
  }) async {
    final clean = query.trim().toLowerCase();
    final results = catalog.where((p) {
      final matchesQuery = clean.isEmpty ||
          p.nameLower.contains(clean) ||
          p.description.toLowerCase().contains(clean);
      final matchesMin = minPrice == null || p.finalPrice >= minPrice;
      final matchesMax = maxPrice == null || p.finalPrice <= maxPrice;
      return matchesQuery && matchesMin && matchesMax;
    }).take(limit).toList();
    return Result.success(results);
  }

  @override
  Future<List<String>> getSuggestions(String query) async {
    return [];
  }

  @override
  void invalidateCache() {}
}

class FakeHttpClient extends http.BaseClient {
  final Future<http.Response> Function(http.Request request) handler;
  FakeHttpClient(this.handler);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final req = request as http.Request;
    final res = await handler(req);
    return http.StreamedResponse(
      Stream.value(res.bodyBytes),
      res.statusCode,
      headers: res.headers,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<ProductModel> testProducts;
  late FakeSearchRepository fakeSearchRepo;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime.now();
    testProducts = [
      ProductModel(
        id: 'p1',
        sellerUid: 's1',
        shopId: 'shop1',
        name: 'Cotton Semi-fitted Panjabi',
        nameLower: 'cotton semi-fitted panjabi',
        categoryId: 'Men',
        description: 'Comfortable premium cotton panjabi',
        price: 1800,
        finalPrice: 1600,
        stockQuantity: 15,
        status: ProductStatus.active,
        imageAssetIds: ['https://example.com/panjabi.jpg'],
        isPublic: true,
        createdAt: now,
        updatedAt: now,
      ),
      ProductModel(
        id: 'p2',
        sellerUid: 's1',
        shopId: 'shop1',
        name: 'Wireless ANC Earbuds',
        nameLower: 'wireless anc earbuds',
        categoryId: 'Electronics',
        description: 'Active noise cancelling Bluetooth earbuds',
        price: 3200,
        finalPrice: 2999,
        stockQuantity: 8,
        status: ProductStatus.active,
        imageAssetIds: ['https://example.com/earbuds.jpg'],
        isPublic: true,
        createdAt: now,
        updatedAt: now,
      ),
    ];
    fakeSearchRepo = FakeSearchRepository(testProducts);
  });

  group('AiSearchService Tests', () {
    test('parses structured JSON response from Groq LLM', () async {
      final fakeClient = FakeHttpClient((request) async {
        final mockGroqResponse = {
          'choices': [
            {
              'message': {
                'content': jsonEncode({
                  'reply': 'এখানে সেরা কটন পাঞ্জাবির কালেকশন রয়েছে:',
                  'search_queries': ['panjabi'],
                  'max_price': 2000,
                  'min_price': null,
                  'follow_ups': ['অন্য কালার দেখান', 'এক্সক্লুসিভ কালেকশন'],
                }),
              },
            },
          ],
        };
        return http.Response(jsonEncode(mockGroqResponse), 200, headers: {
          'content-type': 'application/json; charset=utf-8',
        });
      });

      final service = AiSearchService(
        searchRepository: fakeSearchRepo,
        client: fakeClient,
      );

      final result = await service.sendMessage(
        userMessage: '২০০০ টাকার মধ্যে ভালো পাঞ্জাবি আছে?',
        history: [],
        apiKey: 'fake_key',
      );

      expect(result.role, AiChatRole.assistant);
      expect(result.text, 'এখানে সেরা কটন পাঞ্জাবির কালেকশন রয়েছে:');
      expect(result.suggestedFollowUps, ['অন্য কালার দেখান', 'এক্সক্লুসিভ কালেকশন']);
      expect(result.products, hasLength(1));
      expect(result.products.first.name, 'Cotton Semi-fitted Panjabi');
    });

    test('cleans markdown code fences around LLM response correctly', () async {
      final fakeClient = FakeHttpClient((request) async {
        final rawJson = jsonEncode({
          'reply': 'Check out these wireless earbuds:',
          'search_queries': ['earbuds'],
          'follow_ups': ['Battery life?', 'Under 2500'],
        });
        final fencedContent = '```json\n$rawJson\n```';
        final mockGroqResponse = {
          'choices': [
            {
              'message': {
                'content': fencedContent,
              },
            },
          ],
        };
        return http.Response(jsonEncode(mockGroqResponse), 200, headers: {
          'content-type': 'application/json',
        });
      });

      final service = AiSearchService(
        searchRepository: fakeSearchRepo,
        client: fakeClient,
      );

      final result = await service.sendMessage(
        userMessage: 'good earbuds',
        history: [],
        apiKey: 'fake_key',
      );

      expect(result.text, 'Check out these wireless earbuds:');
      expect(result.suggestedFollowUps, ['Battery life?', 'Under 2500']);
      expect(result.products, hasLength(1));
      expect(result.products.first.id, 'p2');
    });

    test('falls back gracefully to catalog search when HTTP fails', () async {
      final fakeClient = FakeHttpClient((request) async {
        return http.Response('Internal Server Error', 500);
      });

      final service = AiSearchService(
        searchRepository: fakeSearchRepo,
        client: fakeClient,
      );

      final result = await service.sendMessage(
        userMessage: 'Panjabi',
        history: [],
        apiKey: 'fake_key',
      );

      expect(result.role, AiChatRole.assistant);
      expect(result.products, isNotEmpty);
      expect(result.products.first.name, contains('Panjabi'));
    });

    test('saves and loads multi-session chat history from SharedPreferences', () async {
      final service = AiSearchService(
        searchRepository: fakeSearchRepo,
      );

      final session1 = AiChatSession(id: 'sess-1', title: 'Eid Shopping');
      final session2 = AiChatSession(id: 'sess-2', title: 'Tech Gadgets');

      await service.saveSessions('user-abc', [session1, session2]);

      final loadedSessions = await service.loadSessions('user-abc');
      expect(loadedSessions, hasLength(2));
      expect(loadedSessions.any((s) => s.title == 'Eid Shopping'), isTrue);
      expect(loadedSessions.any((s) => s.title == 'Tech Gadgets'), isTrue);

      final messages = [
        AiChatMessage(id: 'm1', role: AiChatRole.user, text: 'Hello AI'),
        AiChatMessage(id: 'm2', role: AiChatRole.assistant, text: 'Hello! How can I help?'),
      ];

      await service.saveMessages('user-abc', 'sess-1', messages);
      final loadedMessages = await service.loadMessages('user-abc', 'sess-1');
      expect(loadedMessages, hasLength(2));
      expect(loadedMessages.first.text, 'Hello AI');
      expect(loadedMessages.last.text, 'Hello! How can I help?');

      await service.deleteSession('user-abc', 'sess-1');
      final afterDelete = await service.loadSessions('user-abc');
      expect(afterDelete, hasLength(1));
      expect(afterDelete.first.id, 'sess-2');
    });
  });
}
