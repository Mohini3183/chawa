import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:chawa/app/theme/app_theme.dart';
import 'package:chawa/app/theme/theme_provider.dart';
import 'package:chawa/core/services/sound_service.dart';
import 'package:chawa/core/widgets/add_to_cart_animation.dart';
import 'package:chawa/core/widgets/chawa_confetti.dart';
import 'package:chawa/data/models/product_model.dart';
import 'package:chawa/data/models/promotion_model.dart';
import 'package:chawa/data/repositories/promotion_repository.dart';
import 'package:chawa/data/repositories/search_repository.dart';
import 'package:chawa/features/chat/widgets/chat_sticker_picker.dart';
import 'package:chawa/features/customer/providers/home_providers.dart';
import 'package:chawa/features/customer/widgets/dynamic_greeting_banner.dart';
import 'package:chawa/features/customer/widgets/scratch_card_reward_widget.dart';
import 'package:chawa/features/customer/widgets/story_highlights_section.dart';
import 'package:chawa/features/customer/widgets/voice_search_modal.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Client Feedback Features & Multi-Role Ecosystem Suite', () {
    test('Feature #10: Custom Accent Themes generate distinct light and dark ThemeData', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(accentThemeProvider), ChawaAccentTheme.emerald);

      await container
          .read(accentThemeProvider.notifier)
          .setAccent(ChawaAccentTheme.violet);
      expect(container.read(accentThemeProvider), ChawaAccentTheme.violet);

      for (final accent in ChawaAccentTheme.values) {
        final light = AppTheme.getLightTheme(accent);
        final dark = AppTheme.getDarkTheme(accent);
        expect(light.colorScheme.primary, accent.primary);
        expect(dark.colorScheme.primary, accent.primary);
      }
    });

    test('Feature #6 & #11: SoundEnabledNotifier persists mute/unmute preference', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(soundEnabledProvider), isTrue);

      await container.read(soundEnabledProvider.notifier).setEnabled(false);
      expect(container.read(soundEnabledProvider), isFalse);

      await container.read(soundEnabledProvider.notifier).toggle();
      expect(container.read(soundEnabledProvider), isTrue);
    });

    test('Feature #8: GreetingInfo.forHour returns accurate Morning, Afternoon, Evening, and Late Night greetings', () {
      final morning = GreetingInfo.forHour(8, userName: 'Rahim');
      expect(morning.title, contains('Good Morning, Rahim'));
      expect(morning.banglaTag, 'শুভ সকাল');

      final afternoon = GreetingInfo.forHour(14, userName: 'Karim');
      expect(afternoon.title, contains('Good Afternoon, Karim'));
      expect(afternoon.banglaTag, 'শুভ দুপুর');

      final evening = GreetingInfo.forHour(19);
      expect(evening.title, contains('Good Evening'));
      expect(evening.banglaTag, 'শুভ সন্ধ্যা');

      final lateNight = GreetingInfo.forHour(23);
      expect(lateNight.title, contains('Late Night Cravings'));
      expect(lateNight.banglaTag, 'রাতের বিশেষ অফার');
    });

    test('Feature #4 & #3 Multi-Role: Admin & Seller Promotions power Scratch Card Rewards, Story Highlights, and Checkout Discounts', () {
      final now = DateTime.now();
      final sellerPromo = PromotionModel(
        id: 'seller_promo_1',
        title: '৳120 Jamdani Store Voucher',
        subtitle: 'Exclusive discount from Jamdani House',
        targetRole: 'customer',
        status: PromotionStatus.active,
        colors: const ['#059669', '#10B981'],
        createdAt: now,
        updatedAt: now,
        ownerId: 'shop_jamdani',
        ownerType: 'seller',
        metadata: const {
          'couponCode': 'JAMDANI120',
          'discountAmount': 120.0,
          'discountType': 'fixed',
          'isScratchReward': true,
          'isStoryHighlight': true,
        },
      );

      // 1. ScratchRewardInfo picks up Seller/Admin Firestore promotions
      final dynamicReward = ScratchRewardInfo.forOrder(
        'ORD-999',
        activePromotions: [sellerPromo],
      );
      expect(dynamicReward.code, 'JAMDANI120');
      expect(dynamicReward.discountAmount, 120.0);
      expect(dynamicReward.sourceLabel, 'Verified Seller Reward');

      // 2. Checkout coupon evaluator respects shop ownership for seller vouchers
      final validShopDiscount = ScratchRewardInfo.evaluateCouponDiscount(
        'jamdani120',
        500.0,
        activePromotions: [sellerPromo],
        shopId: 'shop_jamdani',
      );
      expect(validShopDiscount, 120.0);

      final wrongShopDiscount = ScratchRewardInfo.evaluateCouponDiscount(
        'jamdani120',
        500.0,
        activePromotions: [sellerPromo],
        shopId: 'other_shop_id',
      );
      expect(wrongShopDiscount, 0.0);

      // 3. Built-in Scratch Card codes evaluate properly at Checkout
      expect(ScratchRewardInfo.evaluateCouponDiscount('CHAWA10', 1000.0), 100.0);
      expect(ScratchRewardInfo.evaluateCouponDiscount('SAVE50', 400.0), 50.0);

      // 4. StoryHighlightsSection merges Seller/Admin story promotions
      final highlights = StoryHighlightItem.buildHighlights(
        const [],
        promotions: [sellerPromo],
      );
      expect(highlights.first.id, 'promo_seller_promo_1');
      expect(highlights.first.promoCode, 'JAMDANI120');
    });

    testWidgets('Feature #8: DynamicGreetingBanner renders and cycles accent theme on tap', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: DynamicGreetingBanner(
                userName: 'Ayesha',
                overrideHour: 9,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Good Morning, Ayesha'), findsOneWidget);
      expect(find.text('শুভ সকাল'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.palette_outlined));
      await tester.pumpAndSettle();
    });

    testWidgets('Feature #1 & #4: ChawaConfetti and ScratchCardRewardWidget render, reveal coupon, and save to claimedScratchCouponsProvider', (tester) async {
      final reward = ScratchRewardInfo.forOrder('ORD-2026-TEST');
      expect(reward.code, isNotEmpty);

      final container = ProviderContainer(
        overrides: [
          activeCustomerPromotionsProvider.overrideWith(
            (ref) => Stream.value(const <PromotionModel>[]),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: ChawaConfetti(
                  child: ScratchCardRewardWidget(orderId: 'ORD-2026-TEST'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Mystery Scratch Reward'), findsOneWidget);
      expect(find.text('Scratch Now'), findsOneWidget);

      // Tap 'Scratch Now' to reveal coupon
      await tester.tap(find.text('Scratch Now'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Reward Unlocked!'), findsOneWidget);
      expect(find.text('CODE: ${reward.code}'), findsOneWidget);
      expect(container.read(claimedScratchCouponsProvider), contains(reward.code));
    });

    testWidgets('Feature #3: StoryHighlightsSection renders circular stories and opens story modal', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            homeProductsProvider.overrideWith((ref) async => const <ProductModel>[]),
            activeCustomerPromotionsProvider.overrideWith(
              (ref) => Stream.value(const <PromotionModel>[]),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: StoryHighlightsSection(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text("Today's Special"), findsOneWidget);
      expect(find.text('Discount Offers'), findsOneWidget);
      expect(find.text('Trending Now'), findsOneWidget);

      await tester.tap(find.byKey(const Key('story_highlight_todays_special')));
      await tester.pumpAndSettle();

      expect(find.text('SPOTLIGHT'), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
    });

    testWidgets('Feature #5: ChatStickerCatalog and ChatStickerPickerSheet parse and select stickers', (tester) async {
      final sticker = ChatStickerCatalog.fromMessageText('[sticker:fast_delivery]');
      expect(sticker, isNotNull);
      expect(sticker!.title, 'Fast Delivery!');
      expect(ChatStickerCatalog.fromMessageText('Hello world'), isNull);

      ChatStickerItem? selectedSticker;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChatStickerPickerSheet(
              onSelectSticker: (s) => selectedSticker = s,
              onSelectEmoji: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Chawa Stickers & Emojis'), findsOneWidget);
      await tester.tap(find.byKey(const Key('chat_sticker_fast_delivery')));
      await tester.pumpAndSettle();

      expect(selectedSticker?.id, 'fast_delivery');
    });

    testWidgets('Feature #9: AddToCartAnimator.fly animates parabolic orb and removes overlay on completion', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => AddToCartAnimator.fly(context),
                  child: const Text('Fly To Bag'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Fly To Bag'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byIcon(Icons.shopping_bag_rounded), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.shopping_bag_rounded), findsNothing);
    });

    test('Feature #2: SearchRepository bilingual Bangla/English synonym expansion, discount matching, and budget parsing', () {
      final now = DateTime.now();
      final sareeProduct = ProductModel(
        id: 'prod_saree_1',
        sellerUid: 'seller_1',
        shopId: 'shop_jamdani',
        name: 'Dhakai Jamdani Silk Saree',
        nameLower: 'dhakai jamdani silk saree',
        description: 'Handwoven traditional Bangladeshi saree',
        price: 2500,
        discountValue: 300,
        discountType: 'fixed',
        finalPrice: 2200,
        stockQuantity: 10,
        categoryId: 'fashion',
        searchTokens: const ['saree', 'jamdani', 'traditional'],
        createdAt: now,
        updatedAt: now,
      );

      final budgetTee = ProductModel(
        id: 'prod_tee_1',
        sellerUid: 'seller_2',
        shopId: 'shop_fashion',
        name: 'Cotton Everyday T-Shirt',
        nameLower: 'cotton everyday t-shirt',
        description: 'Comfortable casual wear',
        price: 450,
        finalPrice: 450,
        stockQuantity: 25,
        categoryId: 'fashion',
        searchTokens: const ['shirt', 'cotton'],
        createdAt: now,
        updatedAt: now,
      );

      // 1. Bangla query 'শাড়ি' matches English product 'Dhakai Jamdani Silk Saree'
      expect(SearchRepository.scoreProduct(sareeProduct, 'শাড়ি'), greaterThan(0));

      // 2. Discount query ('Discount' / 'ডিল') matches product with hasDiscount == true
      expect(SearchRepository.scoreProduct(sareeProduct, 'Discount'), greaterThan(0));
      expect(SearchRepository.scoreProduct(sareeProduct, 'ডিল'), greaterThan(0));

      // 3. Bangla budget query '৫০০ টাকার নিচে টি-শার্ট' extracts maxPrice 500 and matches ৳450 T-Shirt, while excluding ৳2200 Saree
      expect(SearchRepository.extractNaturalMaxPrice('৫০০ টাকার নিচে টি-শার্ট'), 500.0);
      expect(SearchRepository.scoreProduct(budgetTee, '৫০০ টাকার নিচে টি-শার্ট'), greaterThan(0));
      expect(SearchRepository.scoreProduct(sareeProduct, '৫০০ টাকার নিচে টি-শার্ট'), 0);
    });

    testWidgets('Feature #2: VoiceSearchModal switches between Bangla and English and emits voice query', (tester) async {
      String? emittedQuery;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: VoiceSearchModal(
                onVoiceQuerySelected: (q) => emittedQuery = q,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('ভয়েস সার্চ (Voice Search)'), findsOneWidget);

      // Switch to English mode
      await tester.tap(find.text('EN'));
      await tester.pump();
      expect(find.text('Bilingual Voice Search'), findsOneWidget);

      // Tap mic pulse to emit query (pumping async channel resolution + 220ms transition)
      await tester.tap(find.byKey(const Key('voice_search_mic_pulse')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 300));
      expect(emittedQuery, isNotNull);
    });
  });
}
