import 'package:flutter/material.dart';
import '../../data/models/category_model.dart';
import '../widgets/app_image.dart';

/// Predefined curated Apple Human Interface Guidelines-style category icon preset.
class CategoryPresetIcon {
  final String id;
  final String label;
  final IconData icon;
  final Color color;
  final Color lightBgColor;
  final Color darkBgColor;

  const CategoryPresetIcon({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
    required this.lightBgColor,
    required this.darkBgColor,
  });

  Color backgroundColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? darkBgColor : lightBgColor;
  }
}

/// Helper utility for resolving, rendering, and selecting category icons
/// across Customer, Seller, and Admin interfaces.
class CategoryIconHelper {
  CategoryIconHelper._();

  /// Curated presets following Apple HIG rounded iconography and vibrant pastel palette.
  static const List<CategoryPresetIcon> presets = [
    CategoryPresetIcon(
      id: 'electronics',
      label: 'Electronics & Tech',
      icon: Icons.devices_rounded,
      color: Color(0xFF007AFF), // iOS Blue
      lightBgColor: Color(0xFFE5F1FF),
      darkBgColor: Color(0x33007AFF),
    ),
    CategoryPresetIcon(
      id: 'fashion',
      label: 'Fashion & Apparel',
      icon: Icons.checkroom_rounded,
      color: Color(0xFFAF52DE), // iOS Purple
      lightBgColor: Color(0xFFF6EEFB),
      darkBgColor: Color(0x33AF52DE),
    ),
    CategoryPresetIcon(
      id: 'groceries',
      label: 'Groceries & Food',
      icon: Icons.local_grocery_store_rounded,
      color: Color(0xFF34C759), // iOS Green
      lightBgColor: Color(0xFFEBF9EE),
      darkBgColor: Color(0x3334C759),
    ),
    CategoryPresetIcon(
      id: 'beauty',
      label: 'Beauty & Health',
      icon: Icons.spa_rounded,
      color: Color(0xFFFF2D55), // iOS Pink
      lightBgColor: Color(0xFFFFEEF2),
      darkBgColor: Color(0x33FF2D55),
    ),
    CategoryPresetIcon(
      id: 'home',
      label: 'Home & Living',
      icon: Icons.weekend_rounded,
      color: Color(0xFFFF9500), // iOS Orange
      lightBgColor: Color(0xFFFFF4E5),
      darkBgColor: Color(0x33FF9500),
    ),
    CategoryPresetIcon(
      id: 'sports',
      label: 'Sports & Outdoors',
      icon: Icons.fitness_center_rounded,
      color: Color(0xFFFF3B30), // iOS Red
      lightBgColor: Color(0xFFFFECEB),
      darkBgColor: Color(0x33FF3B30),
    ),
    CategoryPresetIcon(
      id: 'books',
      label: 'Books & Stationery',
      icon: Icons.auto_stories_rounded,
      color: Color(0xFF5856D6), // iOS Indigo
      lightBgColor: Color(0xFFEEEEFC),
      darkBgColor: Color(0x335856D6),
    ),
    CategoryPresetIcon(
      id: 'kids',
      label: 'Baby, Kids & Toys',
      icon: Icons.child_care_rounded,
      color: Color(0xFFFF9F0A), // iOS Amber
      lightBgColor: Color(0xFFFFF6E6),
      darkBgColor: Color(0x33FF9F0A),
    ),
    CategoryPresetIcon(
      id: 'auto',
      label: 'Motors & Automotive',
      icon: Icons.directions_car_rounded,
      color: Color(0xFF30B0C7), // iOS Teal
      lightBgColor: Color(0xFFE8F8FA),
      darkBgColor: Color(0x3330B0C7),
    ),
    CategoryPresetIcon(
      id: 'jewelry',
      label: 'Jewelry & Watches',
      icon: Icons.watch_rounded,
      color: Color(0xFFBF5AF2), // iOS Lavender
      lightBgColor: Color(0xFFF7ECFD),
      darkBgColor: Color(0x33BF5AF2),
    ),
    CategoryPresetIcon(
      id: 'pets',
      label: 'Pet Supplies',
      icon: Icons.pets_rounded,
      color: Color(0xFF64D2FF), // iOS Light Blue
      lightBgColor: Color(0xFFEEF9FF),
      darkBgColor: Color(0x3364D2FF),
    ),
    CategoryPresetIcon(
      id: 'gaming',
      label: 'Gaming & Consoles',
      icon: Icons.sports_esports_rounded,
      color: Color(0xFF5E5CE6), // iOS Deep Indigo
      lightBgColor: Color(0xFFEEEEFD),
      darkBgColor: Color(0x335E5CE6),
    ),
    CategoryPresetIcon(
      id: 'pharmacy',
      label: 'Health & Pharmacy',
      icon: Icons.medication_rounded,
      color: Color(0xFF32D74B), // iOS Mint
      lightBgColor: Color(0xFFEAFBEC),
      darkBgColor: Color(0x3332D74B),
    ),
    CategoryPresetIcon(
      id: 'tools',
      label: 'Hardware & Tools',
      icon: Icons.handyman_rounded,
      color: Color(0xFF8E8E93), // iOS Gray
      lightBgColor: Color(0xFFF2F2F7),
      darkBgColor: Color(0x338E8E93),
    ),
    CategoryPresetIcon(
      id: 'gifts',
      label: 'Gifts & Crafts',
      icon: Icons.card_giftcard_rounded,
      color: Color(0xFFFF375F), // iOS Rose
      lightBgColor: Color(0xFFFFEDF1),
      darkBgColor: Color(0x33FF375F),
    ),
    CategoryPresetIcon(
      id: 'music',
      label: 'Audio & Music',
      icon: Icons.headphones_rounded,
      color: Color(0xFF0A84FF), // iOS Ocean
      lightBgColor: Color(0xFFE8F3FF),
      darkBgColor: Color(0x330A84FF),
    ),
    CategoryPresetIcon(
      id: 'bags',
      label: 'Bags & Luggage',
      icon: Icons.luggage_rounded,
      color: Color(0xFFA2845E), // iOS Brown
      lightBgColor: Color(0xFFF8F4EE),
      darkBgColor: Color(0x33A2845E),
    ),
    CategoryPresetIcon(
      id: 'footwear',
      label: 'Shoes & Footwear',
      icon: Icons.hiking_rounded,
      color: Color(0xFFFF6482), // iOS Coral
      lightBgColor: Color(0xFFFFEFF2),
      darkBgColor: Color(0x33FF6482),
    ),
    CategoryPresetIcon(
      id: 'general',
      label: 'General Shopping',
      icon: Icons.local_mall_rounded,
      color: Color(0xFF007AFF),
      lightBgColor: Color(0xFFE5F1FF),
      darkBgColor: Color(0x33007AFF),
    ),
  ];

  /// Find a preset by its ID.
  static CategoryPresetIcon? getPresetById(String? id) {
    if (id == null || id.isEmpty) return null;
    try {
      return presets.firstWhere((p) => p.id == id.toLowerCase().trim());
    } catch (_) {
      return null;
    }
  }

  /// Intelligently resolves the best preset icon for any CategoryModel.
  /// 1. If `iconUrl` is a preset key, return that preset.
  /// 2. If `iconUrl` is not a web URL, check if it matches a preset.
  /// 3. Otherwise, fuzzy match the English name, Bengali name, or slug against keywords.
  /// 4. Fallback to `general`.
  static CategoryPresetIcon resolveCategoryIcon(CategoryModel category) {
    // 1. Direct ID match on iconUrl (if stored as preset key)
    final direct = getPresetById(category.iconUrl);
    if (direct != null) return direct;

    // 2. Fuzzy match against nameEn and slug
    final text = '${category.nameEn} ${category.slug} ${category.nameBn}'.toLowerCase();

    if (text.contains('electr') ||
        text.contains('gadget') ||
        text.contains('device') ||
        text.contains('phone') ||
        text.contains('laptop') ||
        text.contains('comput') ||
        text.contains('tech') ||
        text.contains('ইলেকট্রনিক্স')) {
      return getPresetById('electronics')!;
    }

    if (text.contains('fashion') ||
        text.contains('cloth') ||
        text.contains('apparel') ||
        text.contains('dress') ||
        text.contains('wear') ||
        text.contains('shirt') ||
        text.contains('pant') ||
        text.contains('পোশাক') ||
        text.contains('ফ্যাশন')) {
      return getPresetById('fashion')!;
    }

    if (text.contains('grocer') ||
        text.contains('food') ||
        text.contains('supermarket') ||
        text.contains('snack') ||
        text.contains('market') ||
        text.contains('beverage') ||
        text.contains('মুদি') ||
        text.contains('খাবার')) {
      return getPresetById('groceries')!;
    }

    if (text.contains('beaut') ||
        text.contains('cosmetic') ||
        text.contains('skincare') ||
        text.contains('makeup') ||
        text.contains('spa') ||
        text.contains('salon') ||
        text.contains('রূপচর্চা')) {
      return getPresetById('beauty')!;
    }

    if (text.contains('home') ||
        text.contains('furnitur') ||
        text.contains('decor') ||
        text.contains('living') ||
        text.contains('kitchen') ||
        text.contains('bed') ||
        text.contains('বাড়ি') ||
        text.contains('আসবাবপত্র')) {
      return getPresetById('home')!;
    }

    if (text.contains('sport') ||
        text.contains('fitness') ||
        text.contains('gym') ||
        text.contains('outdoor') ||
        text.contains('workout') ||
        text.contains('খেলাধুলা')) {
      return getPresetById('sports')!;
    }

    if (text.contains('book') ||
        text.contains('stationery') ||
        text.contains('read') ||
        text.contains('novel') ||
        text.contains('বই') ||
        text.contains('খাতা')) {
      return getPresetById('books')!;
    }

    if (text.contains('baby') ||
        text.contains('kid') ||
        text.contains('child') ||
        text.contains('toy') ||
        text.contains('শিশু') ||
        text.contains('খেলনা')) {
      return getPresetById('kids')!;
    }

    if (text.contains('auto') ||
        text.contains('car') ||
        text.contains('motor') ||
        text.contains('bike') ||
        text.contains('vehicle') ||
        text.contains('গাড়ি')) {
      return getPresetById('auto')!;
    }

    if (text.contains('jewel') ||
        text.contains('watch') ||
        text.contains('gold') ||
        text.contains('diamond') ||
        text.contains('ring') ||
        text.contains('গহনা') ||
        text.contains('ঘড়ি')) {
      return getPresetById('jewelry')!;
    }

    if (text.contains('pet') ||
        text.contains('dog') ||
        text.contains('cat') ||
        text.contains('animal') ||
        text.contains('পোষা প্রাণী')) {
      return getPresetById('pets')!;
    }

    if (text.contains('game') ||
        text.contains('gaming') ||
        text.contains('console') ||
        text.contains('esport')) {
      return getPresetById('gaming')!;
    }

    if (text.contains('medic') ||
        text.contains('pharma') ||
        text.contains('health') ||
        text.contains('drug') ||
        text.contains('ঔষধ')) {
      return getPresetById('pharmacy')!;
    }

    if (text.contains('tool') ||
        text.contains('hardw') ||
        text.contains('repair') ||
        text.contains('diy') ||
        text.contains('যন্ত্রপাতি')) {
      return getPresetById('tools')!;
    }

    if (text.contains('gift') ||
        text.contains('craft') ||
        text.contains('party') ||
        text.contains('উপহার')) {
      return getPresetById('gifts')!;
    }

    if (text.contains('music') ||
        text.contains('sound') ||
        text.contains('audio') ||
        text.contains('headphone') ||
        text.contains('গান')) {
      return getPresetById('music')!;
    }

    if (text.contains('bag') ||
        text.contains('luggage') ||
        text.contains('travel') ||
        text.contains('backpack') ||
        text.contains('ব্যাগ')) {
      return getPresetById('bags')!;
    }

    if (text.contains('shoe') ||
        text.contains('footwear') ||
        text.contains('sneaker') ||
        text.contains('জুতা')) {
      return getPresetById('footwear')!;
    }

    return getPresetById('general')!;
  }

  /// Whether the given iconUrl represents a web image URL
  static bool isWebUrl(String? iconUrl) {
    if (iconUrl == null) return false;
    final trimmed = iconUrl.trim().toLowerCase();
    return trimmed.startsWith('http://') || trimmed.startsWith('https://');
  }

  /// Builds a unified, beautiful Apple HIG-style Category Icon widget.
  static Widget buildIconWidget({
    required BuildContext context,
    required CategoryModel category,
    double size = 26,
    double containerSize = 56,
    BorderRadius? borderRadius,
    bool showBackground = true,
    Color? overrideIconColor,
    Color? overrideBgColor,
  }) {
    final radius = borderRadius ?? BorderRadius.circular(16);
    final preset = resolveCategoryIcon(category);

    // If iconUrl is a real web image, render it
    if (isWebUrl(category.iconUrl)) {
      return Container(
        width: containerSize,
        height: containerSize,
        decoration: BoxDecoration(
          color: overrideBgColor ?? preset.backgroundColor(context),
          borderRadius: radius,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: AppImage(
            category.iconUrl!,
            fit: BoxFit.cover,
            width: containerSize,
            height: containerSize,
            placeholder: Center(
              child: Icon(
                preset.icon,
                color: overrideIconColor ?? preset.color,
                size: size,
              ),
            ),
            errorWidget: Center(
              child: Icon(
                preset.icon,
                color: overrideIconColor ?? preset.color,
                size: size,
              ),
            ),
          ),
        ),
      );
    }

    // Otherwise render the resolved Apple HIG preset icon
    final bgColor = showBackground
        ? (overrideBgColor ?? preset.backgroundColor(context))
        : Colors.transparent;

    return Container(
      width: containerSize,
      height: containerSize,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: radius,
      ),
      child: Center(
        child: Icon(
          preset.icon,
          color: overrideIconColor ?? preset.color,
          size: size,
        ),
      ),
    );
  }
}
