import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scratcher/scratcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/chawa_colors.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/widgets/chawa_confetti.dart';
import '../../../core/widgets/chawa_snackbar.dart';
import '../../../data/models/promotion_model.dart';
import '../../../data/repositories/promotion_repository.dart';

/// Persists coupon codes unlocked by the customer via post-order Scratch Cards
/// so they can be applied with one tap at Checkout.
final claimedScratchCouponsProvider =
    StateNotifierProvider<ClaimedScratchCouponsNotifier, List<String>>((ref) {
  return ClaimedScratchCouponsNotifier();
});

class ClaimedScratchCouponsNotifier extends StateNotifier<List<String>> {
  static const _storageKey = 'claimed_scratch_coupons';

  ClaimedScratchCouponsNotifier() : super(const []) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_storageKey);
    if (saved != null) {
      state = saved;
    }
  }

  Future<void> addCoupon(String code) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty || state.contains(normalized)) return;
    final updated = [normalized, ...state];
    state = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_storageKey, updated);
  }

  Future<void> removeCoupon(String code) async {
    final normalized = code.trim().toUpperCase();
    if (!state.contains(normalized)) return;
    final updated = state.where((c) => c != normalized).toList();
    state = updated;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_storageKey, updated);
  }
}

/// Deterministic reward model for the post-order Scratch Card (Feature #4),
/// powered by Admin & Seller promotions in Firestore with built-in fallback rewards.
class ScratchRewardInfo {
  final String code;
  final String title;
  final String subtitle;
  final double discountAmount;
  final String discountType; // 'fixed' or 'percent'
  final String sourceLabel; // 'Platform Reward' or 'Seller Voucher'

  const ScratchRewardInfo({
    required this.code,
    required this.title,
    required this.subtitle,
    required this.discountAmount,
    this.discountType = 'fixed',
    this.sourceLabel = 'Platform Reward',
  });

  static const List<ScratchRewardInfo> defaultRewards = [
    ScratchRewardInfo(
      code: 'CHAWA10',
      title: '10% OFF Coupon',
      subtitle: 'Valid on your next Chawa order',
      discountAmount: 10,
      discountType: 'percent',
    ),
    ScratchRewardInfo(
      code: 'SAVE50',
      title: '৳50 Bonus Discount',
      subtitle: 'Instant savings on any verified shop item',
      discountAmount: 50,
      discountType: 'fixed',
    ),
    ScratchRewardInfo(
      code: 'VIPFREE',
      title: '৳60 Delivery Pass',
      subtitle: 'Covers standard Dhaka delivery fee on your next checkout',
      discountAmount: 60,
      discountType: 'fixed',
    ),
    ScratchRewardInfo(
      code: 'SUPER15',
      title: '15% OFF Flash Voucher',
      subtitle: 'Special loyalty reward for shopping today',
      discountAmount: 15,
      discountType: 'percent',
    ),
  ];

  static ScratchRewardInfo forOrder(
    String orderId, {
    List<PromotionModel> activePromotions = const [],
  }) {
    final hash = orderId.codeUnits.fold<int>(0, (prev, elem) => prev + elem);

    // Prioritize Admin & Seller Scratch Card promotions from Firestore
    final scratchPromos = activePromotions
        .where(
          (p) =>
              p.status == PromotionStatus.active &&
              p.isScratchReward &&
              p.couponCode != null &&
              p.discountAmount > 0,
        )
        .toList();

    if (scratchPromos.isNotEmpty) {
      final chosen = scratchPromos[hash % scratchPromos.length];
      return ScratchRewardInfo(
        code: chosen.couponCode!,
        title: chosen.title,
        subtitle: chosen.subtitle,
        discountAmount: chosen.discountAmount,
        discountType: chosen.discountType,
        sourceLabel: chosen.ownerType == 'seller'
            ? 'Verified Seller Reward'
            : 'Chawa Platform Reward',
      );
    }

    return defaultRewards[hash % defaultRewards.length];
  }

  /// Evaluates a coupon code (from Admin/Seller Firestore promotions or built-in Scratch Rewards)
  /// against a cart subtotal and returns the BDT ৳ discount (or 0.0 if invalid).
  static double evaluateCouponDiscount(
    String rawCode,
    double subtotal, {
    List<PromotionModel> activePromotions = const [],
    String? shopId,
  }) {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty || subtotal <= 0) return 0.0;

    // 1. Check live Admin & Seller promotions from Firestore
    for (final promo in activePromotions) {
      if (promo.status == PromotionStatus.active &&
          promo.couponCode == code &&
          promo.discountAmount > 0) {
        if (promo.ownerType == 'platform' ||
            shopId == null ||
            promo.ownerId == shopId) {
          return promo.computeDiscountFor(subtotal);
        }
      }
    }

    // 2. Check built-in Scratch Card reward codes
    for (final reward in defaultRewards) {
      if (reward.code == code) {
        if (reward.discountType == 'percent') {
          return (subtotal * (reward.discountAmount / 100.0))
              .clamp(0.0, subtotal);
        }
        return reward.discountAmount.clamp(0.0, subtotal);
      }
    }

    return 0.0;
  }
}

/// Interactive Digital Scratch Card Reward Widget (Feature #4).
class ScratchCardRewardWidget extends ConsumerStatefulWidget {
  final String orderId;

  const ScratchCardRewardWidget({
    super.key,
    required this.orderId,
  });

  @override
  ConsumerState<ScratchCardRewardWidget> createState() =>
      _ScratchCardRewardWidgetState();
}

class _ScratchCardRewardWidgetState
    extends ConsumerState<ScratchCardRewardWidget> {
  final GlobalKey<ScratcherState> _scratchKey = GlobalKey<ScratcherState>();
  bool _isRevealed = false;

  void _onRevealed(ScratchRewardInfo reward) {
    if (_isRevealed) return;
    setState(() {
      _isRevealed = true;
    });
    SoundService.playScratchReveal(ref);
    ref.read(claimedScratchCouponsProvider.notifier).addCoupon(reward.code);
    if (mounted) {
      ChawaConfetti.burst(context);
    }
  }

  void _revealInstantly(ScratchRewardInfo reward) {
    _scratchKey.currentState?.reveal(
      duration: const Duration(milliseconds: 400),
    );
    _onRevealed(reward);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activePromos =
        ref.watch(activeCustomerPromotionsProvider).valueOrNull ?? const [];
    final reward = ScratchRewardInfo.forOrder(
      widget.orderId,
      activePromotions: activePromos,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.card_giftcard_rounded,
                  color: Color(0xFFD97706),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isRevealed
                          ? '🎉 Reward Unlocked!'
                          : 'Mystery Scratch Reward',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    Text(
                      _isRevealed
                          ? '${reward.sourceLabel} • Saved to your Checkout Vouchers'
                          : 'Scratch the golden card below to win a coupon!',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (!_isRevealed)
                TextButton(
                  onPressed: () => _revealInstantly(reward),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 32),
                  ),
                  child: const Text(
                    'Scratch Now',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFD97706),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: _isRevealed
                ? _buildRevealedContent(context, isDark, reward)
                : Stack(
                    children: [
                      Scratcher(
                        key: _scratchKey,
                        brushSize: 38,
                        threshold: 35,
                        color: const Color(0xFFD97706),
                        onChange: (value) {
                          if (value > 5 && value < 35) {
                            HapticFeedback.selectionClick();
                          }
                        },
                        onThreshold: () => _onRevealed(reward),
                        child: _buildRevealedContent(context, isDark, reward),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: Container(
                            alignment: Alignment.center,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.28),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.auto_awesome_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Swipe to Scratch Foil',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildRevealedContent(
    BuildContext context,
    bool isDark,
    ScratchRewardInfo reward,
  ) {
    return Container(
      width: double.infinity,
      height: 126,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF064E3B), const Color(0xFF1E293B)]
              : [const Color(0xFFECFDF5), const Color(0xFFFFFBEB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            reward.title,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: isDark ? Colors.white : const Color(0xFF065F46),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            reward.subtitle,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: context.colors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              Clipboard.setData(ClipboardData(text: reward.code));
              HapticFeedback.lightImpact();
              ChawaSnackbar.show(
                context,
                message: 'Coupon code ${reward.code} copied!',
                type: SnackbarType.success,
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'CODE: ${reward.code}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.copy_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
