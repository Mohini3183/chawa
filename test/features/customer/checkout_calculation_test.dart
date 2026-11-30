import 'package:flutter_test/flutter_test.dart';
import 'package:chawa/data/models/cart_model.dart';

// Standalone delivery calculation helper matching CheckoutScreen business rules
double calculateDeliveryFee({
  required double subtotal,
  required String address,
  required String city,
}) {
  if (subtotal >= 1500.0) {
    return 0.0; // Free delivery over ৳1500
  }
  final fullText = '$address $city'.toLowerCase();
  final dhakaAreas = [
    'dhaka',
    'mirpur',
    'gulshan',
    'banani',
    'dhanmondi',
    'uttara',
    'mohammadpur',
    'motijheel',
    'tejgaon',
    'ramna',
    'palton',
    'savar',
    'keraniganj',
    'tonggi',
    'bashundhara',
    'rampura',
    'badda',
    'khilgaon',
    'malibagh',
    'shyamoli',
    'jatrabari',
    '1200',
    '1205',
    '1207',
    '1209',
    '1212',
    '1213',
    '1215',
    '1216',
    '1219',
    '1229',
    '1230',
  ];
  final isDhaka = dhakaAreas.any((area) => fullText.contains(area));
  if (fullText.trim().isEmpty || isDhaka) {
    return 60.0; // Inside Dhaka metro zone
  }
  return 120.0; // Outside Dhaka / Nationwide zone
}

void main() {
  group('Checkout & Cart Calculation Invariants', () {
    test('CartItem and CartModel calculate subtotal and total quantities accurately', () {
      final item1 = CartItemModel(
        productId: 'prod_1',
        name: 'Organic Honey',
        price: 450.0,
        finalPrice: 400.0,
        quantity: 2,
        stockQuantity: 10,
        condition: 'New',
      );

      final item2 = CartItemModel(
        productId: 'prod_2',
        name: 'Pure Mustard Oil',
        price: 250.0,
        finalPrice: 250.0,
        quantity: 1,
        stockQuantity: 5,
        condition: 'New',
      );

      expect(item1.subtotal, 800.0);
      expect(item2.subtotal, 250.0);

      final cart = CartModel(
        shopId: 'shop_agro_1',
        shopName: 'Agro Organics',
        items: [item1, item2],
      );

      expect(cart.totalItems, 3);
      expect(cart.subtotal, 1050.0);
      expect(cart.isNotEmpty, isTrue);
    });

    test('Inside Dhaka metro calculates standard ৳60 fee for subtotal < 1500', () {
      final feeDhanmondi = calculateDeliveryFee(
        subtotal: 500.0,
        address: 'House 12, Road 27',
        city: 'Dhanmondi, Dhaka',
      );
      expect(feeDhanmondi, 60.0);

      final feeUttara = calculateDeliveryFee(
        subtotal: 800.0,
        address: 'Sector 3',
        city: 'Uttara',
      );
      expect(feeUttara, 60.0);

      final feeZip = calculateDeliveryFee(
        subtotal: 600.0,
        address: 'Mohakhali DOHS',
        city: 'Postal 1212',
      );
      expect(feeZip, 60.0);
    });

    test('Outside Dhaka metro calculates ৳120 fee for subtotal < 1500', () {
      final feeChittagong = calculateDeliveryFee(
        subtotal: 600.0,
        address: 'GEC Circle',
        city: 'Chattogram',
      );
      expect(feeChittagong, 120.0);

      final feeSylhet = calculateDeliveryFee(
        subtotal: 900.0,
        address: 'Zindabazar',
        city: 'Sylhet',
      );
      expect(feeSylhet, 120.0);

      final feeRajshahi = calculateDeliveryFee(
        subtotal: 1200.0,
        address: 'Shaheb Bazar',
        city: 'Rajshahi',
      );
      expect(feeRajshahi, 120.0);
    });

    test('Orders with subtotal >= 1500 receive free delivery across all regions', () {
      final freeDhaka = calculateDeliveryFee(
        subtotal: 1500.0,
        address: 'Gulshan 2',
        city: 'Dhaka',
      );
      expect(freeDhaka, 0.0);

      final freeChittagong = calculateDeliveryFee(
        subtotal: 2400.0,
        address: 'Agrabad C/A',
        city: 'Chittagong',
      );
      expect(freeChittagong, 0.0);
    });

    test('Financial Total Invariant: Subtotal + DeliveryFee - Discount', () {
      const subtotal = 1200.0;
      final deliveryFee = calculateDeliveryFee(
        subtotal: subtotal,
        address: 'Banani',
        city: 'Dhaka',
      );
      const discount = 150.0;
      final total = subtotal + deliveryFee - discount;

      expect(deliveryFee, 60.0);
      expect(total, 1110.0);
      expect(total > 0, isTrue);
    });
  });
}
