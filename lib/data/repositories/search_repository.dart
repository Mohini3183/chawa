import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/firestore_paths.dart';
import '../../core/utils/result.dart';
import '../models/enums/shop_status.dart';
import '../models/product_model.dart';

final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  return SearchRepository(firestore: FirebaseFirestore.instance);
});

class SearchRepository {
  final FirebaseFirestore _firestore;
  
  // In-memory cache to save Firestore read quota and provide 0ms typing responses
  List<ProductModel>? _cachedCatalog;
  DateTime? _cacheTimestamp;
  static const Duration _cacheDuration = Duration(minutes: 5);

  SearchRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  /// Retrieves active catalog, with in-memory caching to avoid Firestore quota exhaustion
  Future<List<ProductModel>> _getCatalog() async {
    final now = DateTime.now();
    if (_cachedCatalog != null &&
        _cacheTimestamp != null &&
        now.difference(_cacheTimestamp!) < _cacheDuration) {
      return _cachedCatalog!;
    }

    try {
      final snapshot = await _firestore
          .collection(FirestorePaths.products)
          .where('status', isEqualTo: ProductStatus.active.name)
          .where('isPublic', isEqualTo: true)
          .limit(100)
          .get();

      _cachedCatalog = snapshot.docs
          .map((doc) => ProductModel.fromMap(doc.data(), docId: doc.id))
          .toList();
      _cacheTimestamp = now;
      return _cachedCatalog!;
    } catch (_) {
      return _cachedCatalog ?? [];
    }
  }

  static const Map<String, List<String>> _bilingualSynonyms = {
    'শাড়ি': ['saree', 'sari', 'silk', 'jamdani', 'traditional', 'fashion', 'ethnic', 'শাড়ি', 'শাড়ি'],
    'শাড়ি': ['saree', 'sari', 'silk', 'jamdani', 'traditional', 'fashion', 'ethnic', 'শাড়ি', 'শাড়ি'],
    'পাঞ্জাবি': ['panjabi', 'punjabi', 'kurta', 'traditional', 'fashion', 'ethnic', 'পাঞ্জাবি'],
    'টি-শার্ট': ['shirt', 't-shirt', 'tshirt', 'tee', 'fashion', 'clothing', 'wear', 'cotton'],
    'টিশার্ট': ['shirt', 't-shirt', 'tshirt', 'tee', 'fashion', 'clothing', 'wear'],
    'জামা': ['shirt', 'dress', 'fashion', 'clothing', 'wear', 'apparel'],
    'জুতা': ['shoe', 'shoes', 'footwear', 'sneaker', 'sandal', 'boot'],
    'গ্যাজেট': ['gadget', 'gadgets', 'electronics', 'earbud', 'headphone', 'watch', 'smart', 'phone', 'tech', 'audio'],
    'ইলেকট্রনিক্স': ['electronics', 'gadget', 'gadgets', 'earbud', 'headphone', 'watch', 'smart', 'phone', 'tech'],
    'গ্রোসারি': ['grocery', 'groceries', 'food', 'organic', 'fresh', 'honey', 'tea', 'oil', 'rice', 'spice'],
    'খাবার': ['grocery', 'groceries', 'food', 'organic', 'fresh', 'snack', 'honey', 'tea'],
    'অর্গানিক': ['organic', 'grocery', 'groceries', 'food', 'fresh', 'natural', 'honey'],
    'বিউটি': ['beauty', 'cosmetic', 'skincare', 'care', 'cream', 'serum', 'lotion'],
    'কসমেটিকস': ['beauty', 'cosmetic', 'skincare', 'care', 'makeup'],
    'traditional': ['traditional', 'saree', 'sari', 'panjabi', 'punjabi', 'kurta', 'jamdani', 'silk', 'fashion'],
    'gadgets': ['gadget', 'gadgets', 'electronics', 'earbud', 'headphone', 'watch', 'smart', 'tech'],
    'groceries': ['grocery', 'groceries', 'food', 'organic', 'fresh', 'honey', 'tea', 'rice'],
  };

  static const Set<String> _discountKeywords = {
    'discount',
    'discounts',
    'deal',
    'deals',
    'offer',
    'offers',
    'sale',
    'flash',
    'ডিল',
    'অফার',
    'ছাড়',
    'ছাড়',
    'ডিসকাউন্ট',
  };

  /// Expands a query in Bangla or English into normalized bilingual search tokens.
  static List<String> expandBilingualTokens(String rawQuery) {
    final clean = rawQuery.trim().toLowerCase();
    if (clean.isEmpty) return const [];
    final rawWords = clean
        .split(RegExp(r'[\s,•|]+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final expanded = <String>{...rawWords};
    for (final word in rawWords) {
      for (final entry in _bilingualSynonyms.entries) {
        if (word.contains(entry.key) || entry.key.contains(word)) {
          expanded.addAll(entry.value);
        }
      }
    }
    return expanded.toList();
  }

  /// Extracts an implicit maximum price from natural language queries like
  /// "under 500" or "৫০০ টাকার নিচে".
  static double? extractNaturalMaxPrice(String rawQuery) {
    final normalized = rawQuery
        .replaceAll('০', '0')
        .replaceAll('১', '1')
        .replaceAll('২', '2')
        .replaceAll('৩', '3')
        .replaceAll('৪', '4')
        .replaceAll('৫', '5')
        .replaceAll('৬', '6')
        .replaceAll('৭', '7')
        .replaceAll('৮', '8')
        .replaceAll('৯', '9')
        .toLowerCase();
    if (normalized.contains('under') ||
        normalized.contains('below') ||
        normalized.contains('নিচে') ||
        normalized.contains('মধ্যে')) {
      final match = RegExp(r'(\d{2,6})').firstMatch(normalized);
      if (match != null) {
        return double.tryParse(match.group(1)!);
      }
    }
    return null;
  }

  /// Scores a product against a Bangla or English search query.
  static int scoreProduct(
    ProductModel p,
    String rawQuery, {
    double? minPrice,
    double? maxPrice,
  }) {
    final cleanQuery = rawQuery.trim().toLowerCase();
    if (cleanQuery.isEmpty) return 0;

    final effectiveMaxPrice = maxPrice ?? extractNaturalMaxPrice(cleanQuery);
    if (minPrice != null && p.finalPrice < minPrice) return 0;
    if (effectiveMaxPrice != null && p.finalPrice > effectiveMaxPrice) return 0;

    int score = 0;
    final nameLower = p.name.toLowerCase();
    final descLower = p.description.toLowerCase();
    final catLower = p.categoryId.toLowerCase();
    final subcatLower = p.subcategoryId?.toLowerCase() ?? '';

    if (nameLower == cleanQuery) {
      score += 100;
    } else if (nameLower.startsWith(cleanQuery)) {
      score += 50;
    } else if (nameLower.contains(cleanQuery)) {
      score += 30;
    }

    final expandedWords = expandBilingualTokens(cleanQuery);
    final isDiscountQuery = expandedWords.any(_discountKeywords.contains);
    if (isDiscountQuery && p.hasDiscount) {
      score += 45;
    }

    for (final word in expandedWords) {
      if (word.length < 2) continue;
      if (nameLower.contains(word)) score += 15;
      if (catLower.contains(word) || subcatLower.contains(word)) score += 10;
      if (p.searchTokens.any((t) => t.toLowerCase().contains(word))) score += 8;
      if (descLower.contains(word)) score += 3;
    }

    // If the query was purely a budget filter (e.g. "under 500" / "৫০০ টাকার নিচে")
    // and the product passed effectiveMaxPrice, reward it so budget searches return results.
    if (score == 0 && effectiveMaxPrice != null && p.finalPrice <= effectiveMaxPrice) {
      score += 20;
    }

    return score;
  }

  /// Lightning Fuzzy Search: Handles English, Bengali, prefixes, and multi-word phrases
  Future<Result<List<ProductModel>>> searchProducts(
    String query, {
    int limit = 20,
    double? minPrice,
    double? maxPrice,
    String? sortBy, // 'price_asc', 'price_desc', 'rating', 'sales'
  }) async {
    try {
      final cleanQuery = query.trim().toLowerCase();
      if (cleanQuery.isEmpty) return Result.success([]);

      final catalog = await _getCatalog();
      final scoredProducts = <MapEntry<ProductModel, int>>[];

      for (final p in catalog) {
        final score = scoreProduct(
          p,
          cleanQuery,
          minPrice: minPrice,
          maxPrice: maxPrice,
        );
        if (score > 0) {
          scoredProducts.add(MapEntry(p, score));
        }
      }

      // Sort by score or user-selected sort
      scoredProducts.sort((a, b) {
        if (sortBy == 'price_asc') {
          return a.key.finalPrice.compareTo(b.key.finalPrice);
        }
        if (sortBy == 'price_desc') {
          return b.key.finalPrice.compareTo(a.key.finalPrice);
        }
        if (sortBy == 'rating') {
          return b.key.ratingAverage.compareTo(a.key.ratingAverage);
        }
        if (sortBy == 'sales') {
          return b.key.salesCount.compareTo(a.key.salesCount);
        }
        return b.value.compareTo(a.value); // Relevance default
      });

      final result = scoredProducts.take(limit).map((e) => e.key).toList();
      return Result.success(result);
    } catch (e) {
      return Result.failure('Search failed: $e');
    }
  }

  /// Instant search suggestions as the user types
  Future<List<String>> getSuggestions(String query) async {
    final clean = query.trim().toLowerCase();
    if (clean.length < 2) return [];

    final catalog = await _getCatalog();
    final suggestions = <String>{};

    for (final p in catalog) {
      if (p.name.toLowerCase().contains(clean)) {
        suggestions.add(p.name);
      }
      if (p.categoryId.toLowerCase().contains(clean)) {
        suggestions.add(p.categoryId.toUpperCase());
      }
      if (suggestions.length >= 5) break;
    }

    return suggestions.toList();
  }

  /// Manually invalidate cache when a product is added or edited
  void invalidateCache() {
    _cachedCatalog = null;
    _cacheTimestamp = null;
  }
}
