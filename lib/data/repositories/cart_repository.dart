import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cart_model.dart';
import '../../core/utils/result.dart';

final cartRepositoryProvider = Provider<CartRepository>((ref) {
  throw UnimplementedError(
    'cartRepositoryProvider must be overridden in ProviderScope',
  );
});

class CartRepository {
  final SharedPreferences _prefs;
  static const String _cartKey = 'chawa_local_cart';

  CartRepository(this._prefs);

  /// Load cart from local storage
  CartModel loadCart() {
    try {
      final jsonStr = _prefs.getString(_cartKey);
      if (jsonStr == null || jsonStr.isEmpty) {
        return const CartModel();
      }
      return CartModel.fromJson(jsonStr);
    } catch (e) {
      return const CartModel(); // Fallback to empty on error
    }
  }

  /// Save cart to local storage
  Future<Result<void>> saveCart(CartModel cart) async {
    try {
      if (cart.isEmpty) {
        await _prefs.remove(_cartKey);
      } else {
        await _prefs.setString(_cartKey, cart.toJson());
      }
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to save cart: $e');
    }
  }

  /// Clear cart
  Future<Result<void>> clearCart() async {
    try {
      await _prefs.remove(_cartKey);
      return Result.success(null);
    } catch (e) {
      return Result.failure('Failed to clear cart: $e');
    }
  }
}
