import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:chawa/features/customer/providers/cart_providers.dart';
import 'package:chawa/data/repositories/cart_repository.dart';
import 'package:chawa/data/models/product_model.dart';
import 'package:chawa/data/models/cart_model.dart';
import 'package:chawa/core/utils/result.dart';
import 'package:mockito/mockito.dart';

class MockCartRepository extends Mock implements CartRepository {
  @override
  CartModel loadCart() => CartModel(items: [], shopId: null, shopName: null);

  @override
  Future<Result<void>> saveCart(CartModel cart) async => Result.success(null);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('CartNotifier enforces single-shop rule', () async {
    final mockRepo = MockCartRepository();
    final container = ProviderContainer(
      overrides: [cartRepositoryProvider.overrideWithValue(mockRepo)],
    );
    addTearDown(container.dispose);

    final cartNotifier = container.read(cartProvider.notifier);

    final product1 = ProductModel(
      id: 'prod_1',
      shopId: 'shop_1',
      sellerUid: 'seller_1',
      categoryId: 'cat_1',
      name: 'Product 1',
      nameLower: 'product 1',
      description: '',
      primaryImageUrl: '',
      price: 100,
      finalPrice: 100,
      stockQuantity: 10,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final product2 = ProductModel(
      id: 'prod_2',
      shopId: 'shop_2', // Different shop
      sellerUid: 'seller_2',
      categoryId: 'cat_2',
      name: 'Product 2',
      nameLower: 'product 2',
      description: '',
      primaryImageUrl: '',
      price: 200,
      finalPrice: 200,
      stockQuantity: 10,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    // First item should add successfully
    await cartNotifier.addItem(product1);

    var state = container.read(cartProvider);
    expect(state.items.length, 1);
    expect(state.shopId, 'shop_1');

    // Second item from a different shop should throw an exception
    expect(
      () => cartNotifier.addItem(product2),
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'message',
          contains('DIFFERENT_SHOP'),
        ),
      ),
    );

    // Cart state should remain unchanged
    state = container.read(cartProvider);
    expect(state.items.length, 1);
    expect(state.shopId, 'shop_1');
  });
}
