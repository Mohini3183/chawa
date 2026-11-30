import '../models/enums/shop_status.dart';
import '../models/product_model.dart';
import '../models/shop_model.dart';

/// Centralized High-Quality Mock Catalog for Chawa Marketplace.
/// Ensures that Categories, Verified Shops, Search, and Product Lists share a rich,
/// vibrant, and consistent data set across all offline and fallback scenarios.
class MockCatalog {
  static List<ShopModel> getShops() {
    return [
      ShopModel(
        id: 'shop_mock_1',
        ownerUid: 'owner_mock_1',
        name: 'Chawa Official Electronics',
        nameLower: 'chawa official electronics',
        coverUrl:
            'https://images.unsplash.com/photo-1550009158-9ebf69173e03?w=500',
        logoUrl:
            'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?w=200',
        description:
            'Top quality gadgets and electronics with official brand warranty.',
        address: {
          'fullAddress': 'Gulshan 2, Dhaka',
          'street': 'Gulshan 2, Dhaka',
        },
        verificationStatus: 'approved',
        status: ShopStatus.active,
        ratingAverage: 4.9,
        ratingCount: 142,
        createdAt: DateTime.now().subtract(const Duration(days: 60)),
        updatedAt: DateTime.now(),
      ),
      ShopModel(
        id: 'shop_mock_2',
        ownerUid: 'owner_mock_2',
        name: 'Dhaka Fashion Hub',
        nameLower: 'dhaka fashion hub',
        coverUrl:
            'https://images.unsplash.com/photo-1441986300917-64674bd600d8?w=500',
        logoUrl:
            'https://images.unsplash.com/photo-1483985988355-763728e1935b?w=200',
        description:
            'Trendy apparel and seasonal collections for men and women.',
        address: {
          'fullAddress': 'Dhanmondi 27, Dhaka',
          'street': 'Dhanmondi 27, Dhaka',
        },
        verificationStatus: 'approved',
        status: ShopStatus.active,
        ratingAverage: 4.8,
        ratingCount: 89,
        createdAt: DateTime.now().subtract(const Duration(days: 45)),
        updatedAt: DateTime.now(),
      ),
      ShopModel(
        id: 'shop_mock_3',
        ownerUid: 'owner_mock_3',
        name: 'Gadget Galaxy Dhaka',
        nameLower: 'gadget galaxy dhaka',
        coverUrl:
            'https://images.unsplash.com/photo-1526738549149-8e07eca6c147?w=500',
        logoUrl:
            'https://images.unsplash.com/photo-1531297484001-80022131f5a1?w=200',
        description:
            'Premium smartwatches, earbuds, and gaming gear at unbeatable prices.',
        address: {
          'fullAddress': 'Banani 11, Dhaka',
          'street': 'Banani 11, Dhaka',
        },
        verificationStatus: 'approved',
        status: ShopStatus.active,
        ratingAverage: 4.7,
        ratingCount: 115,
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
        updatedAt: DateTime.now(),
      ),
      ShopModel(
        id: 'shop_mock_4',
        ownerUid: 'owner_mock_4',
        name: 'Heritage Handloom BD',
        nameLower: 'heritage handloom bd',
        coverUrl:
            'https://images.unsplash.com/photo-1610030469983-98e550d6193c?w=500',
        logoUrl:
            'https://images.unsplash.com/photo-1583391733956-3750e0ff4e8b?w=200',
        description:
            'Authentic Jamdani, Muslin, and traditional ethnic attire directly from master weavers.',
        address: {
          'fullAddress': 'Mirpur 10, Dhaka',
          'street': 'Mirpur 10, Dhaka',
        },
        verificationStatus: 'approved',
        status: ShopStatus.active,
        ratingAverage: 4.9,
        ratingCount: 210,
        createdAt: DateTime.now().subtract(const Duration(days: 90)),
        updatedAt: DateTime.now(),
      ),
    ];
  }

  static List<ProductModel> getProducts({String? shopId}) {
    final all = [
      // ─── Cat 1: Men's Fashion ───
      ProductModel(
        id: 'prod_1_shirt',
        shopId: 'shop_mock_2',
        sellerUid: 'owner_mock_2',
        name: 'Men\'s Classic Slim Fit Cotton Shirt',
        nameLower: 'mens classic slim fit cotton shirt',
        description:
            '100% premium breathable cotton shirt for casual and office wear. Available in multiple sizes.',
        price: 2450,
        discountValue: 450,
        finalPrice: 2000,
        stockQuantity: 50,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1617137984095-74e4e5e3613f?w=500',
        ],
        categoryId: 'cat_1',
        searchTokens: [
          'shirt',
          'cotton',
          'men',
          'fashion',
          'casual',
          'clothing',
        ],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 4.8,
        ratingCount: 72,
        createdAt: DateTime.now().subtract(const Duration(days: 12)),
        updatedAt: DateTime.now(),
      ),
      ProductModel(
        id: 'prod_1_jacket',
        shopId: 'shop_mock_2',
        sellerUid: 'owner_mock_2',
        name: 'Premium Denim Trucker Jacket - Navy Wash',
        nameLower: 'premium denim trucker jacket - navy wash',
        description:
            'Rugged vintage wash denim jacket with tailored fit and durable stitching for timeless style.',
        price: 4200,
        discountValue: 600,
        finalPrice: 3600,
        stockQuantity: 25,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1576995853123-5a10305d93c0?w=500',
        ],
        categoryId: 'cat_1',
        searchTokens: [
          'jacket',
          'denim',
          'men',
          'fashion',
          'outerwear',
          'blue',
        ],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 4.9,
        ratingCount: 45,
        createdAt: DateTime.now().subtract(const Duration(days: 8)),
        updatedAt: DateTime.now(),
      ),
      ProductModel(
        id: 'prod_1_blazer',
        shopId: 'shop_mock_2',
        sellerUid: 'owner_mock_2',
        name: 'Tailored Fit Wool Blend Formal Blazer',
        nameLower: 'tailored fit wool blend formal blazer',
        description:
            'Sophisticated single-breasted blazer crafted from Italian wool blend for business and formal evenings.',
        price: 8500,
        discountValue: 1000,
        finalPrice: 7500,
        stockQuantity: 15,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1507679799987-c73779587ccf?w=500',
        ],
        categoryId: 'cat_1',
        searchTokens: ['blazer', 'suit', 'men', 'formal', 'office', 'fashion'],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 4.7,
        ratingCount: 31,
        createdAt: DateTime.now().subtract(const Duration(days: 15)),
        updatedAt: DateTime.now(),
      ),

      // ─── Cat 2: Women's Clothing ───
      ProductModel(
        id: 'prod_2_dress',
        shopId: 'shop_mock_2',
        sellerUid: 'owner_mock_2',
        name: 'Designer Floral Print Summer Midi Dress',
        nameLower: 'designer floral print summer midi dress',
        description:
            'Lightweight chiffon summer dress with vibrant botanical prints and flattering A-line silhouette.',
        price: 3800,
        discountValue: 500,
        finalPrice: 3300,
        stockQuantity: 40,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1572804013309-59a88b7e92f1?w=500',
        ],
        categoryId: 'cat_2',
        searchTokens: ['dress', 'floral', 'summer', 'women', 'fashion', 'midi'],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 4.9,
        ratingCount: 94,
        createdAt: DateTime.now().subtract(const Duration(days: 6)),
        updatedAt: DateTime.now(),
      ),
      ProductModel(
        id: 'prod_2_tunic',
        shopId: 'shop_mock_4',
        sellerUid: 'owner_mock_4',
        name: 'Elegant Silk Embroidered Tunic Kurti',
        nameLower: 'elegant silk embroidered tunic kurti',
        description:
            'Hand-embroidered pure silk kurti with delicate motif patterns. Perfect for traditional and casual wear.',
        price: 4500,
        discountValue: 700,
        finalPrice: 3800,
        stockQuantity: 30,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1583391733956-3750e0ff4e8b?w=500',
        ],
        categoryId: 'cat_2',
        searchTokens: ['kurti', 'tunic', 'silk', 'women', 'ethnic', 'fashion'],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 4.8,
        ratingCount: 68,
        createdAt: DateTime.now().subtract(const Duration(days: 14)),
        updatedAt: DateTime.now(),
      ),
      ProductModel(
        id: 'prod_2_trousers',
        shopId: 'shop_mock_2',
        sellerUid: 'owner_mock_2',
        name: 'Women\'s High-Waist Wide Leg Trousers',
        nameLower: 'womens high-waist wide leg trousers',
        description:
            'Premium stretch crepe trousers with tailored waist and fluid drape for seamless transition from work to evening.',
        price: 2900,
        discountValue: 400,
        finalPrice: 2500,
        stockQuantity: 35,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1509631179647-0177331693ae?w=500',
        ],
        categoryId: 'cat_2',
        searchTokens: [
          'trousers',
          'pants',
          'women',
          'wide leg',
          'fashion',
          'workwear',
        ],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 4.7,
        ratingCount: 52,
        createdAt: DateTime.now().subtract(const Duration(days: 9)),
        updatedAt: DateTime.now(),
      ),

      // ─── Cat 3: Gadgets & Tech ───
      ProductModel(
        id: 'prod_3_xm5',
        shopId: 'shop_mock_1',
        sellerUid: 'owner_mock_1',
        name: 'Sony WH-1000XM5 Wireless Headphones',
        nameLower: 'sony wh-1000xm5 wireless headphones',
        description:
            'Industry-leading noise canceling headphones with 30-hour battery life and crystal clear hands-free calling.',
        price: 38500,
        discountValue: 3500,
        finalPrice: 35000,
        stockQuantity: 25,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=500',
        ],
        categoryId: 'cat_3',
        searchTokens: [
          'sony',
          'headphones',
          'wireless',
          'xm5',
          'audio',
          'gadget',
          'electronics',
        ],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 4.9,
        ratingCount: 156,
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
        updatedAt: DateTime.now(),
      ),
      ProductModel(
        id: 'prod_3_ipad',
        shopId: 'shop_mock_1',
        sellerUid: 'owner_mock_1',
        name: 'Apple iPad Air M2 11-inch Space Gray',
        nameLower: 'apple ipad air m2 11-inch space gray',
        description:
            'Supercharged by the Apple M2 chip. Features a Liquid Retina display, 12MP landscape camera, and Wi-Fi 6E.',
        price: 82000,
        discountValue: 5000,
        finalPrice: 77000,
        stockQuantity: 15,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1544244015-0df4b3ffc6b0?w=500',
        ],
        categoryId: 'cat_3',
        searchTokens: [
          'apple',
          'ipad',
          'air',
          'm2',
          'tablet',
          'tech',
          'gadget',
          'electronics',
        ],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 5.0,
        ratingCount: 88,
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
        updatedAt: DateTime.now(),
      ),
      ProductModel(
        id: 'prod_3_earbuds',
        shopId: 'shop_mock_3',
        sellerUid: 'owner_mock_3',
        name: 'Pro Wireless Active Noise Cancelling Earbuds',
        nameLower: 'pro wireless active noise cancelling earbuds',
        description:
            'High fidelity audio with 30-hour battery life, active noise cancellation, and IPX5 water resistance.',
        price: 4500,
        discountValue: 700,
        finalPrice: 3800,
        stockQuantity: 45,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1590658268037-6bf12165a8df?w=500',
        ],
        categoryId: 'cat_3',
        searchTokens: [
          'earbuds',
          'wireless',
          'audio',
          'noise cancelling',
          'bluetooth',
          'gadget',
        ],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 4.8,
        ratingCount: 112,
        createdAt: DateTime.now().subtract(const Duration(days: 7)),
        updatedAt: DateTime.now(),
      ),
      ProductModel(
        id: 'prod_3_keyboard',
        shopId: 'shop_mock_3',
        sellerUid: 'owner_mock_3',
        name: 'Mechanical RGB Gaming Keyboard - Red Switches',
        nameLower: 'mechanical rgb gaming keyboard - red switches',
        description:
            'Ultra-fast linear mechanical switches with customizable per-key RGB backlighting and aluminum frame.',
        price: 6200,
        discountValue: 800,
        finalPrice: 5400,
        stockQuantity: 20,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1587829741301-dc798b83add3?w=500',
        ],
        categoryId: 'cat_3',
        searchTokens: [
          'keyboard',
          'mechanical',
          'gaming',
          'rgb',
          'pc',
          'gadget',
        ],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 4.8,
        ratingCount: 64,
        createdAt: DateTime.now().subtract(const Duration(days: 18)),
        updatedAt: DateTime.now(),
      ),

      // ─── Cat 4: Footwear & Shoes ───
      ProductModel(
        id: 'prod_4_pegasus',
        shopId: 'shop_mock_1',
        sellerUid: 'owner_mock_1',
        name: 'Nike Air Zoom Pegasus 40 Running Shoes',
        nameLower: 'nike air zoom pegasus 40 running shoes',
        description:
            'Responsive cushioning in the Pegasus provides an energized ride for everyday road running.',
        price: 14200,
        discountValue: 1200,
        finalPrice: 13000,
        stockQuantity: 40,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=500',
        ],
        categoryId: 'cat_4',
        searchTokens: [
          'nike',
          'shoes',
          'running',
          'pegasus',
          'sports',
          'footwear',
          'sneakers',
        ],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 4.9,
        ratingCount: 142,
        createdAt: DateTime.now().subtract(const Duration(days: 8)),
        updatedAt: DateTime.now(),
      ),
      ProductModel(
        id: 'prod_4_ultralight',
        shopId: 'shop_mock_2',
        sellerUid: 'owner_mock_2',
        name: 'Men\'s Ultra-Light Breathable Running Shoes',
        nameLower: 'mens ultra-light breathable running shoes',
        description:
            'Ergonomic sole design for maximum comfort during long marathons and daily workouts.',
        price: 3200,
        discountValue: 400,
        finalPrice: 2800,
        stockQuantity: 30,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1525966222134-fcfa99b8ae77?w=500',
        ],
        categoryId: 'cat_4',
        searchTokens: [
          'shoes',
          'running',
          'sports',
          'breathable',
          'footwear',
          'sneakers',
        ],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 4.7,
        ratingCount: 78,
        createdAt: DateTime.now().subtract(const Duration(days: 11)),
        updatedAt: DateTime.now(),
      ),
      ProductModel(
        id: 'prod_4_oxford',
        shopId: 'shop_mock_4',
        sellerUid: 'owner_mock_4',
        name: 'Handcrafted Genuine Leather Oxford Dress Shoes',
        nameLower: 'handcrafted genuine leather oxford dress shoes',
        description:
            'Pure full-grain leather dress shoes with orthopedic cushioned sole for formal and executive elegance.',
        price: 7500,
        discountValue: 1000,
        finalPrice: 6500,
        stockQuantity: 20,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1614252369475-531eba835eb1?w=500',
        ],
        categoryId: 'cat_4',
        searchTokens: [
          'leather',
          'shoes',
          'oxford',
          'formal',
          'dress shoes',
          'men',
          'footwear',
        ],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 4.9,
        ratingCount: 55,
        createdAt: DateTime.now().subtract(const Duration(days: 22)),
        updatedAt: DateTime.now(),
      ),

      // ─── Cat 5: Watches & Accessories ───
      ProductModel(
        id: 'prod_5_casio',
        shopId: 'shop_mock_3',
        sellerUid: 'owner_mock_3',
        name: 'Casio Edifice Chronograph Stainless Steel Watch',
        nameLower: 'casio edifice chronograph stainless steel watch',
        description:
            'Sophisticated multi-hand chronograph watch with 100-meter water resistance and solid stainless steel band.',
        price: 18900,
        discountValue: 2000,
        finalPrice: 16900,
        stockQuantity: 20,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=500',
        ],
        categoryId: 'cat_5',
        searchTokens: [
          'casio',
          'watch',
          'edifice',
          'chronograph',
          'accessories',
          'men',
        ],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 4.8,
        ratingCount: 95,
        createdAt: DateTime.now().subtract(const Duration(days: 15)),
        updatedAt: DateTime.now(),
      ),
      ProductModel(
        id: 'prod_5_smartwatch',
        shopId: 'shop_mock_3',
        sellerUid: 'owner_mock_3',
        name: 'CyberTech Smart Watch Series 8 AMOLED Display',
        nameLower: 'cybertech smart watch series 8 amoled display',
        description:
            'Always-on AMOLED display with heart rate monitoring, GPS tracking, and titanium casing.',
        price: 6500,
        discountValue: 1000,
        finalPrice: 5500,
        stockQuantity: 25,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1508615039623-a25605d2b022?w=500',
        ],
        categoryId: 'cat_5',
        searchTokens: [
          'smartwatch',
          'watch',
          'amoled',
          'fitness',
          'tech',
          'accessories',
        ],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 4.9,
        ratingCount: 82,
        createdAt: DateTime.now().subtract(const Duration(days: 4)),
        updatedAt: DateTime.now(),
      ),
      ProductModel(
        id: 'prod_5_sunglasses',
        shopId: 'shop_mock_1',
        sellerUid: 'owner_mock_1',
        name: 'Luxury Polarized Aviator Sunglasses - Gold Frame',
        nameLower: 'luxury polarized aviator sunglasses - gold frame',
        description:
            '100% UV protection polarized lenses with lightweight gold-plated titanium frame for timeless elegance.',
        price: 3500,
        discountValue: 500,
        finalPrice: 3000,
        stockQuantity: 30,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1511499767150-a48a237f0083?w=500',
        ],
        categoryId: 'cat_5',
        searchTokens: [
          'sunglasses',
          'aviator',
          'glasses',
          'accessories',
          'fashion',
          'gold',
        ],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 4.7,
        ratingCount: 44,
        createdAt: DateTime.now().subtract(const Duration(days: 19)),
        updatedAt: DateTime.now(),
      ),

      // ─── Cat 6: Traditional Wear ───
      ProductModel(
        id: 'prod_6_jamdani',
        shopId: 'shop_mock_4',
        sellerUid: 'owner_mock_4',
        name: 'Premium Jamdani Silk Saree - Royal Blue & Gold',
        nameLower: 'premium jamdani silk saree - royal blue & gold',
        description:
            'Handwoven traditional Dhakai Jamdani saree with intricate gold zari threadwork. Perfect for festivals and weddings.',
        price: 12500,
        discountValue: 1500,
        finalPrice: 11000,
        stockQuantity: 10,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1610030469983-98e550d6193c?w=500',
        ],
        categoryId: 'cat_6',
        searchTokens: [
          'jamdani',
          'saree',
          'silk',
          'traditional',
          'women',
          'wedding',
          'ethnic',
        ],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 5.0,
        ratingCount: 120,
        createdAt: DateTime.now().subtract(const Duration(days: 12)),
        updatedAt: DateTime.now(),
      ),
      ProductModel(
        id: 'prod_6_muslin',
        shopId: 'shop_mock_4',
        sellerUid: 'owner_mock_4',
        name: 'Authentic Handwoven Muslin Saree - Gold Zari Motif',
        nameLower: 'authentic handwoven muslin saree - gold zari motif',
        description:
            'Ultra-fine sheer muslin saree woven by master artisans in Narayanganj with traditional zari borders.',
        price: 18000,
        discountValue: 2000,
        finalPrice: 16000,
        stockQuantity: 8,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1609357605129-26f69add5d6e?w=500',
        ],
        categoryId: 'cat_6',
        searchTokens: [
          'muslin',
          'saree',
          'silk',
          'traditional',
          'women',
          'luxury',
          'handloom',
        ],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 4.9,
        ratingCount: 48,
        createdAt: DateTime.now().subtract(const Duration(days: 25)),
        updatedAt: DateTime.now(),
      ),
      ProductModel(
        id: 'prod_6_panjabi',
        shopId: 'shop_mock_4',
        sellerUid: 'owner_mock_4',
        name: 'Men\'s Designer Silk Panjabi - Festive Eid Edition',
        nameLower: 'mens designer silk panjabi - festive eid edition',
        description:
            'Luxurious pure tussar silk panjabi with subtle self-embroidery and metallic buttons for festive celebrations.',
        price: 5500,
        discountValue: 700,
        finalPrice: 4800,
        stockQuantity: 35,
        imageAssetIds: [
          'https://images.unsplash.com/photo-1594938298603-c8148c4dae35?w=500',
        ],
        categoryId: 'cat_6',
        searchTokens: [
          'panjabi',
          'kurta',
          'silk',
          'men',
          'traditional',
          'eid',
          'ethnic',
        ],
        isPublic: true,
        status: ProductStatus.active,
        ratingAverage: 4.8,
        ratingCount: 92,
        createdAt: DateTime.now().subtract(const Duration(days: 16)),
        updatedAt: DateTime.now(),
      ),
    ];

    if (shopId != null && shopId.isNotEmpty) {
      final matches = all
          .where((p) => p.shopId == shopId || p.sellerUid == shopId)
          .toList();
      if (matches.isNotEmpty) {
        return matches;
      }
      // If an unknown / auto-created shop is queried, return a subset of products assigned to this shop ID!
      return all
          .take(6)
          .map(
            (p) => p.copyWith(
              id: '${p.id}_$shopId',
              shopId: shopId,
              sellerUid: shopId,
            ),
          )
          .toList();
    }

    return all;
  }

  static List<ProductModel> searchProducts(String token) {
    final all = getProducts();
    if (token.trim().isEmpty) return all;
    final q = token.trim().toLowerCase();
    return all.where((p) {
      if (p.nameLower.contains(q)) return true;
      if (p.description.toLowerCase().contains(q)) return true;
      if (p.categoryId.toLowerCase().contains(q)) return true;
      if (p.searchTokens.any((t) => t.toLowerCase().contains(q))) return true;
      return false;
    }).toList();
  }
}
