import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/cart_model.dart';
import '../../../data/models/order_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/repositories/cart_repository.dart';

class CartNotifier extends Notifier<CartModel> {
  late final CartRepository _repo;

  @override
  CartModel build() {
    _repo = ref.watch(cartRepositoryProvider);
    return _repo.loadCart();
  }

  /// Adds a product to the cart.
  /// Throws an exception if the product belongs to a different shop.
  Future<void> addItem(ProductModel product, {int quantity = 1}) async {
    // 1. Enforce single-shop rule
    if (state.isNotEmpty &&
        state.shopId != null &&
        state.shopId != product.shopId) {
      throw Exception('DIFFERENT_SHOP');
    }

    final List<CartItemModel> updatedItems = List.from(state.items);
    final existingIndex = updatedItems.indexWhere(
      (i) => i.productId == product.id,
    );

    if (existingIndex >= 0) {
      // Update quantity
      final existing = updatedItems[existingIndex];
      final newQuantity = existing.quantity + quantity;

      // Enforce stock limit (if provided)
      if (newQuantity > product.stockQuantity && product.stockQuantity > 0) {
        throw Exception('EXCEEDS_STOCK');
      }

      updatedItems[existingIndex] = existing.copyWith(quantity: newQuantity);
    } else {
      // Add new
      updatedItems.add(
        CartItemModel(
          productId: product.id,
          name: product.name,
          primaryImageUrl: product.primaryImageUrl,
          price: product.price,
          finalPrice: product.finalPrice,
          quantity: quantity,
          stockQuantity: product.stockQuantity,
          condition: product.condition,
        ),
      );
    }

    String resolvedShopName = state.shopName ?? 'Shop';
    if (resolvedShopName == 'Shop') {
      try {
        final shopDoc = await FirebaseFirestore.instance
            .collection('shops')
            .doc(product.shopId)
            .get();
        if (shopDoc.exists && shopDoc.data()?['name'] != null) {
          resolvedShopName = shopDoc.data()!['name'] as String;
        }
      } catch (_) {}
    }

    final oldState = state;
    final newState = state.copyWith(
      shopId: product.shopId,
      shopName: resolvedShopName,
      items: updatedItems,
    );

    state = newState;
    try {
      await _repo.saveCart(newState);
    } catch (e) {
      state = oldState; // Rollback optimistic update on failure (Finding #5)
      rethrow;
    }
  }

  /// Reorder items from a past order (Finding #7)
  Future<void> reorder(OrderModel order) async {
    if (state.isNotEmpty &&
        state.shopId != null &&
        state.shopId != order.shopId) {
      throw Exception('DIFFERENT_SHOP');
    }
    await clearCart();
    final newItems = order.items.map((item) {
      return CartItemModel(
        productId: item.productId,
        name: item.name,
        primaryImageUrl: item.primaryImageUrl,
        price: item.price,
        finalPrice: item.finalPrice,
        quantity: item.quantity,
        stockQuantity: 99,
        condition: item.condition,
      );
    }).toList();

    String resolvedShopName =
        order.shopSnapshot['name'] as String? ?? 'Chawa Shop';
    final newState = CartModel(
      shopId: order.shopId,
      shopName: resolvedShopName,
      items: newItems,
    );
    state = newState;
    await _repo.saveCart(newState);
  }

  Future<void> updateQuantity(String productId, int newQuantity) async {
    if (newQuantity <= 0) {
      await removeItem(productId);
      return;
    }

    final List<CartItemModel> updatedItems = List.from(state.items);
    final index = updatedItems.indexWhere((i) => i.productId == productId);

    if (index >= 0) {
      final existing = updatedItems[index];
      if (newQuantity > existing.stockQuantity && existing.stockQuantity > 0) {
        throw Exception('EXCEEDS_STOCK');
      }
      updatedItems[index] = existing.copyWith(quantity: newQuantity);

      final oldState = state;
      final newState = state.copyWith(items: updatedItems);
      state = newState;
      try {
        await _repo.saveCart(newState);
      } catch (e) {
        state = oldState;
        rethrow;
      }
    }
  }

  Future<void> removeItem(String productId) async {
    final oldState = state;
    final updatedItems = state.items
        .where((i) => i.productId != productId)
        .toList();

    // If cart is empty, clear shopId too
    final newState = updatedItems.isEmpty
        ? const CartModel()
        : state.copyWith(items: updatedItems);

    state = newState;
    try {
      await _repo.saveCart(newState);
    } catch (e) {
      state = oldState;
      rethrow;
    }
  }

  Future<void> clearCart() async {
    final oldState = state;
    state = const CartModel();
    try {
      await _repo.clearCart();
    } catch (e) {
      state = oldState;
      rethrow;
    }
  }
}

final cartProvider = NotifierProvider<CartNotifier, CartModel>(() {
  return CartNotifier();
});
