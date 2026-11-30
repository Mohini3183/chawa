import 'dart:convert';

class CartItemModel {
  final String productId;
  final String name;
  final String? primaryImageUrl;
  final double price;
  final double finalPrice;
  final int quantity;
  final int stockQuantity; // Useful for max limit
  final String condition;

  const CartItemModel({
    required this.productId,
    required this.name,
    this.primaryImageUrl,
    required this.price,
    required this.finalPrice,
    required this.quantity,
    required this.stockQuantity,
    required this.condition,
  });

  double get subtotal => (finalPrice * quantity).roundToDouble();

  CartItemModel copyWith({
    String? productId,
    String? name,
    String? primaryImageUrl,
    double? price,
    double? finalPrice,
    int? quantity,
    int? stockQuantity,
    String? condition,
  }) {
    return CartItemModel(
      productId: productId ?? this.productId,
      name: name ?? this.name,
      primaryImageUrl: primaryImageUrl ?? this.primaryImageUrl,
      price: price ?? this.price,
      finalPrice: finalPrice ?? this.finalPrice,
      quantity: quantity ?? this.quantity,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      condition: condition ?? this.condition,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'name': name,
      'primaryImageUrl': primaryImageUrl,
      'price': price,
      'finalPrice': finalPrice,
      'quantity': quantity,
      'stockQuantity': stockQuantity,
      'condition': condition,
    };
  }

  factory CartItemModel.fromMap(Map<String, dynamic> map) {
    return CartItemModel(
      productId: map['productId'] ?? '',
      name: map['name'] ?? '',
      primaryImageUrl: map['primaryImageUrl'],
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      finalPrice: (map['finalPrice'] as num?)?.toDouble() ?? 0.0,
      quantity: map['quantity']?.toInt() ?? 1,
      stockQuantity: map['stockQuantity']?.toInt() ?? 0,
      condition: map['condition'] ?? 'New',
    );
  }
}

class CartModel {
  final String? shopId; // Single-shop rule enforcement
  final String? shopName;
  final List<CartItemModel> items;

  const CartModel({this.shopId, this.shopName, this.items = const []});

  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;
  int get totalItems => items.fold(0, (sum, item) => sum + item.quantity);
  double get subtotal =>
      items.fold(0.0, (sum, item) => sum + item.subtotal).roundToDouble();

  CartModel copyWith({
    String? shopId,
    String? shopName,
    List<CartItemModel>? items,
  }) {
    return CartModel(
      shopId: shopId ?? this.shopId,
      shopName: shopName ?? this.shopName,
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'shopId': shopId,
      'shopName': shopName,
      'items': items.map((x) => x.toMap()).toList(),
    };
  }

  factory CartModel.fromMap(Map<String, dynamic> map) {
    return CartModel(
      shopId: map['shopId'],
      shopName: map['shopName'],
      items: List<CartItemModel>.from(
        (map['items'] as List<dynamic>? ?? []).map<CartItemModel>(
          (x) => CartItemModel.fromMap(x as Map<String, dynamic>),
        ),
      ),
    );
  }

  String toJson() => json.encode(toMap());
  factory CartModel.fromJson(String source) =>
      CartModel.fromMap(json.decode(source));
}
