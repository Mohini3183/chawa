import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../data/models/product_model.dart';
import '../../../data/repositories/search_repository.dart';

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void updateQuery(String query) {
    state = query;
  }
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(() {
  return SearchQueryNotifier();
});

enum ProductSortOption {
  relevance('Relevance'),
  priceLowToHigh('Price: Low to High'),
  priceHighToLow('Price: High to Low'),
  highestRated('Highest Rated'),
  bestSellers('Best Sellers');

  final String label;
  const ProductSortOption(this.label);
}

final searchSortProvider = StateProvider<ProductSortOption>((ref) => ProductSortOption.relevance);
final searchMinPriceProvider = StateProvider<double?>((ref) => null);
final searchMaxPriceProvider = StateProvider<double?>((ref) => null);

// FutureProvider to fetch results based on the current query, sort, and price filters
final searchResultsProvider = FutureProvider<List<ProductModel>>((ref) async {
  final query = ref.watch(searchQueryProvider);
  if (query.trim().isEmpty) return [];

  final sort = ref.watch(searchSortProvider);
  final minPrice = ref.watch(searchMinPriceProvider);
  final maxPrice = ref.watch(searchMaxPriceProvider);

  String? sortKey;
  switch (sort) {
    case ProductSortOption.priceLowToHigh:
      sortKey = 'price_asc';
      break;
    case ProductSortOption.priceHighToLow:
      sortKey = 'price_desc';
      break;
    case ProductSortOption.highestRated:
      sortKey = 'rating';
      break;
    case ProductSortOption.bestSellers:
      sortKey = 'sales';
      break;
    case ProductSortOption.relevance:
      sortKey = null;
      break;
  }

  final repo = ref.watch(searchRepositoryProvider);
  final result = await repo.searchProducts(
    query,
    minPrice: minPrice,
    maxPrice: maxPrice,
    sortBy: sortKey,
  );

  if (result.isFailure) throw result.error!;
  return result.value!;
});

class RecentSearchesNotifier extends Notifier<List<String>> {
  static const _key = 'chawa_recent_searches';

  @override
  List<String> build() {
    _load();
    return ['Wireless Earbuds', 'Men\'s Shoes', 'Gadgets', 'CyberTech'];
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_key);
    if (list != null && list.isNotEmpty) {
      state = list;
    }
  }

  Future<void> addSearch(String term) async {
    if (term.trim().isEmpty) return;
    final trimmed = term.trim();
    final updated = [
      trimmed,
      ...state.where((s) => s.toLowerCase() != trimmed.toLowerCase()),
    ].take(10).toList();
    state = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, updated);
  }

  Future<void> clearSearches() async {
    state = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}

final recentSearchesProvider =
    NotifierProvider<RecentSearchesNotifier, List<String>>(() {
      return RecentSearchesNotifier();
    });
