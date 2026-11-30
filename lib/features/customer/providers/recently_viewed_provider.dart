import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../data/models/product_model.dart';

class RecentlyViewedItem {
  final String id;
  final String title;
  final double price;
  final String imageUrl;
  final String shopName;

  const RecentlyViewedItem({
    required this.id,
    required this.title,
    required this.price,
    required this.imageUrl,
    required this.shopName,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'price': price,
        'imageUrl': imageUrl,
        'shopName': shopName,
      };

  factory RecentlyViewedItem.fromMap(Map<String, dynamic> map) =>
      RecentlyViewedItem(
        id: map['id'] ?? '',
        title: map['title'] ?? '',
        price: (map['price'] as num?)?.toDouble() ?? 0.0,
        imageUrl: map['imageUrl'] ?? '',
        shopName: map['shopName'] ?? '',
      );
}

class RecentlyViewedNotifier extends StateNotifier<List<RecentlyViewedItem>> {
  static const _prefKey = 'chawa_recently_viewed_items';

  RecentlyViewedNotifier() : super([]) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_prefKey) ?? [];
      final list = raw.map((str) {
        final map = jsonDecode(str) as Map<String, dynamic>;
        return RecentlyViewedItem.fromMap(map);
      }).toList();
      state = list;
    } catch (_) {}
  }

  Future<void> recordView(ProductModel product) async {
    try {
      final item = RecentlyViewedItem(
        id: product.id,
        title: product.name,
        price: product.finalPrice,
        imageUrl: product.primaryImageUrl ?? '',
        shopName: product.shopId,
      );

      // Remove if exists to move to head
      final updated = [
        item,
        ...state.where((i) => i.id != product.id),
      ].take(10).toList();

      state = updated;

      final prefs = await SharedPreferences.getInstance();
      final encoded = updated.map((i) => jsonEncode(i.toMap())).toList();
      await prefs.setStringList(_prefKey, encoded);
    } catch (_) {}
  }

  Future<void> clearHistory() async {
    state = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKey);
  }
}

final recentlyViewedProvider =
    StateNotifierProvider<RecentlyViewedNotifier, List<RecentlyViewedItem>>(
  (ref) => RecentlyViewedNotifier(),
);
