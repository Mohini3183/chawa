import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/ai_chat_message.dart';
import '../models/product_model.dart';
import '../repositories/search_repository.dart';

final aiSearchServiceProvider = Provider<AiSearchService>((ref) {
  return AiSearchService(
    searchRepository: ref.watch(searchRepositoryProvider),
  );
});

class AiSearchService {
  final SearchRepository _searchRepository;
  final http.Client _client;

  static const String _endpoint =
      'https://api.groq.com/openai/v1/chat/completions';
  static const String _primaryModel = 'llama-3.3-70b-versatile';
  static const String _fallbackModel = 'llama-3.1-8b-instant';

  static const String _defaultApiKey = String.fromEnvironment(
    'CHAWA_GROQ_API_KEY',
    defaultValue: '',
  );

  AiSearchService({
    required SearchRepository searchRepository,
    http.Client? client,
  })  : _searchRepository = searchRepository,
        _client = client ?? http.Client();

  static const String _systemPrompt = '''
You are "Chawa AI" (চাওয়া এআই), a warm, intelligent shopping concierge for Chawa: Bangladesh's trusted e-commerce marketplace.
Your mission is to help shoppers find authentic products, compare prices in Taka (৳ BDT), discover gift ideas, and make great purchasing decisions.

LANGUAGE & CULTURE:
- You are fluently bilingual in English and Bengali (বাংলা).
- Always reply in the language the user used. If the user writes in Bangla, reply in natural, polished Bangla. If in English, reply in English.
- You understand authentic Bangladeshi products and vocabulary: Panjabi (পাঞ্জাবি), Saree (শাড়ি), Jamdani (জামদানি), Attar (আতর), Honey (মধু), Mustard oil (সরিষার তেল), Gadgets (গ্যাজেট), Earbuds (ইয়ারবাড), Cosmetics (কসমেটিকস), etc.

RESPONSE FORMAT RULES:
You must reply with a valid JSON object ONLY. Never include markdown code fences or backticks before or after the JSON.
The JSON must have this structure:
{
  "reply": "Friendly conversational reply explaining recommendations and highlights in BDT (৳).",
  "search_queries": ["exact keyword 1", "keyword 2"],
  "max_price": 2500,
  "min_price": null,
  "follow_ups": ["Under ৳2000", "Show cotton only", "Popular brands"]
}

FIELD GUIDELINES:
1. "reply": Engaging, helpful, and concise (2-4 sentences). Highlight key features and prices in ৳ BDT.
2. "search_queries": Array of 1 to 3 search terms to fetch matching products from the database (e.g. ["cotton panjabi", "panjabi"]). If the user simply says "hi" or general chat without product search, keep search_queries empty [].
3. "max_price": Integer or null if user specified a maximum budget (e.g. "under 2000" -> 2000).
4. "min_price": Integer or null if user specified a minimum price.
5. "follow_ups": 2 to 3 smart follow-up suggestions for the user to tap.
''';

  /// Sends user message to AI and performs semantic product search
  Future<AiChatMessage> sendMessage({
    required String userMessage,
    required List<AiChatMessage> history,
    String? apiKey,
  }) async {
    final effectiveKey = (apiKey != null && apiKey.isNotEmpty)
        ? apiKey
        : _defaultApiKey;

    if (effectiveKey.isEmpty) {
      final localMatches = await _fallbackCatalogSearch(userMessage);
      return AiChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        role: AiChatRole.assistant,
        text: localMatches.isNotEmpty
            ? 'Here are some top items from our catalog matching your search:'
            : 'I could not find exact matches right now. Try searching for specific items like "Panjabi", "Sneakers", or "Earbuds".',
        products: localMatches,
      );
    }

    try {
      final messages = <Map<String, String>>[
        {'role': 'system', 'content': _systemPrompt},
      ];

      // Append last 6 turns of conversation history for context
      final recentHistory = history.length > 6
          ? history.sublist(history.length - 6)
          : history;

      for (final msg in recentHistory) {
        messages.add({
          'role': msg.role == AiChatRole.user ? 'user' : 'assistant',
          'content': msg.text,
        });
      }

      messages.add({'role': 'user', 'content': userMessage});

      http.Response response = await _callGroq(
        effectiveKey,
        _primaryModel,
        messages,
      );

      // Fallback to secondary model if primary encounters rate limit or error
      if (response.statusCode != 200) {
        debugPrint(
            'Groq primary model error (${response.statusCode}), trying fallback model...');
        response = await _callGroq(
          effectiveKey,
          _fallbackModel,
          messages,
        );
      }

      if (response.statusCode != 200) {
        // Fallback to local catalog search directly if API fails
        final localMatches = await _fallbackCatalogSearch(userMessage);
        return AiChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          role: AiChatRole.assistant,
          text:
              'Here are some top items from our catalog matching your search:',
          products: localMatches,
        );
      }

      final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final choices = data['choices'] as List<dynamic>?;
      if (choices == null || choices.isEmpty) {
        throw Exception('Empty choices from AI model');
      }

      final rawContent =
          (choices[0]['message']['content'] as String? ?? '').trim();

      return await _parseAiResponse(rawContent, userMessage);
    } catch (e) {
      debugPrint('AiSearchService error: $e');
      // If network fails completely, gracefully search catalog directly
      final localMatches = await _fallbackCatalogSearch(userMessage);
      return AiChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        role: AiChatRole.assistant,
        text: localMatches.isNotEmpty
            ? 'Found these matching products for you:'
            : 'I could not find exact matches right now. Try searching for specific items like "Panjabi", "Sneakers", or "Earbuds".',
        products: localMatches,
      );
    }
  }

  Future<http.Response> _callGroq(
    String apiKey,
    String model,
    List<Map<String, String>> messages,
  ) async {
    return await _client
        .post(
          Uri.parse(_endpoint),
          headers: {
            'Authorization': 'Bearer $apiKey',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'model': model,
            'messages': messages,
            'temperature': 0.3,
            'max_tokens': 500,
            'response_format': {'type': 'json_object'},
          }),
        )
        .timeout(const Duration(seconds: 15));
  }

  Future<AiChatMessage> _parseAiResponse(
    String rawContent,
    String originalUserPrompt,
  ) async {
    String replyText = 'Here are our top recommendations for you:';
    List<String> searchQueries = [];
    double? maxPrice;
    double? minPrice;
    List<String> followUps = [];

    try {
      // Clean up markdown fences if present
      String cleaned = rawContent;
      if (cleaned.startsWith('```json')) {
        cleaned = cleaned.substring(7);
      } else if (cleaned.startsWith('```')) {
        cleaned = cleaned.substring(3);
      }
      if (cleaned.endsWith('```')) {
        cleaned = cleaned.substring(0, cleaned.length - 3);
      }
      cleaned = cleaned.trim();

      final json = jsonDecode(cleaned) as Map<String, dynamic>;
      replyText = json['reply']?.toString() ?? replyText;
      if (json['search_queries'] is List) {
        searchQueries = (json['search_queries'] as List)
            .map((e) => e.toString())
            .where((s) => s.isNotEmpty)
            .toList();
      }
      if (json['max_price'] != null) {
        maxPrice = double.tryParse(json['max_price'].toString());
      }
      if (json['min_price'] != null) {
        minPrice = double.tryParse(json['min_price'].toString());
      }
      if (json['follow_ups'] is List) {
        followUps = (json['follow_ups'] as List)
            .map((e) => e.toString())
            .take(3)
            .toList();
      }
    } catch (_) {
      replyText = rawContent;
    }

    // Query catalog with parsed search queries
    List<ProductModel> matchedProducts = [];
    final queriesToExecute = searchQueries.isNotEmpty
        ? searchQueries
        : [originalUserPrompt];

    for (final q in queriesToExecute) {
      final res = await _searchRepository.searchProducts(
        q,
        limit: 8,
        maxPrice: maxPrice,
        minPrice: minPrice,
      );
      if (res.isSuccess && res.value != null) {
        matchedProducts.addAll(res.value!);
      }
    }

    // Deduplicate and cap at 12 items
    final seen = <String>{};
    matchedProducts =
        matchedProducts.where((p) => seen.add(p.id)).take(12).toList();

    return AiChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: AiChatRole.assistant,
      text: replyText,
      products: matchedProducts,
      suggestedFollowUps: followUps,
    );
  }

  Future<List<ProductModel>> _fallbackCatalogSearch(String query) async {
    try {
      final res = await _searchRepository.searchProducts(query, limit: 6);
      return res.isSuccess ? (res.value ?? []) : [];
    } catch (_) {
      return [];
    }
  }

  // ─── Local Multi-Session Persistence ────────────────────────────────────────

  static String _sessionMetaKey(String? uid) =>
      'chawa_ai_sessions_${uid ?? 'guest'}';
  static String _sessionMessagesKey(String? uid, String sessionId) =>
      'chawa_ai_msgs_${uid ?? 'guest'}_$sessionId';

  Future<List<AiChatSession>> loadSessions(String? uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionMetaKey(uid));
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final sessions = list
          .map((e) => AiChatSession.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      sessions.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return sessions;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSessions(String? uid, List<AiChatSession> sessions) async {
    final prefs = await SharedPreferences.getInstance();
    final list = sessions.map((s) => s.toMap()).toList();
    await prefs.setString(_sessionMetaKey(uid), jsonEncode(list));
  }

  Future<List<AiChatMessage>> loadMessages(
    String? uid,
    String sessionId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionMessagesKey(uid, sessionId));
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => AiChatMessage.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveMessages(
    String? uid,
    String sessionId,
    List<AiChatMessage> messages,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final list = messages.map((m) => m.toMap()).toList();
    final encoded = jsonEncode(list, toEncodable: (nonEncodable) {
      if (nonEncodable is DateTime) {
        return nonEncodable.toIso8601String();
      }
      return nonEncodable.toString();
    });
    await prefs.setString(_sessionMessagesKey(uid, sessionId), encoded);
  }

  Future<void> deleteSession(String? uid, String sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionMessagesKey(uid, sessionId));
    final sessions = await loadSessions(uid);
    sessions.removeWhere((s) => s.id == sessionId);
    await saveSessions(uid, sessions);
  }
}
