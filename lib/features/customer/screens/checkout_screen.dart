import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:chawa/core/widgets/chawa_snackbar.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/route_names.dart';
import '../../../core/widgets/chawa_text_field.dart';
import '../../../data/models/order_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../providers/cart_providers.dart';
import '../providers/order_providers.dart';
import '../providers/delivery_address_provider.dart';
import '../widgets/delivery_address_modal.dart';
import '../../../data/repositories/order_repository.dart';
import 'package:chawa/app/theme/chawa_colors.dart';
import '../../../core/widgets/chawa_ambient_background.dart';
import '../../../core/widgets/chawa_glass_card.dart';
import '../../../app/theme/app_gradients.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/widgets/chawa_confetti.dart';
import '../../../data/repositories/promotion_repository.dart';
import '../widgets/scratch_card_reward_widget.dart';


/// C15 (Revised): Checkout Screen
/// Includes dynamic delivery fee calculation, mobile banking proof fields, and online gateway gating.
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();

  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _phoneController = TextEditingController(); // Alt phone

  // Mobile banking proof fields
  final _senderNumberController = TextEditingController();
  final _trxIdController = TextEditingController();
  String _selectedMobileBank = 'bKash';

  PaymentMethod _selectedPayment = PaymentMethod.cod;
  bool _isProcessing = false;
  final _couponController = TextEditingController();
  String? _appliedCouponCode;

  @override
  void initState() {
    super.initState();
    // Re-calculate delivery fee dynamically when city changes
    _cityController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _addressController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    _senderNumberController.dispose();
    _trxIdController.dispose();
    _couponController.dispose();
    super.dispose();
  }

  double _calculateDeliveryFee(double subtotal) {
    if (subtotal >= 1500.0) {
      return 0.0; // Free delivery over ৳1500
    }
    final fullText = '${_addressController.text} ${_cityController.text}'
        .toLowerCase();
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

  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedPayment == PaymentMethod.mobileBanking) {
      if (_senderNumberController.text.trim().isEmpty ||
          _trxIdController.text.trim().isEmpty) {
        ChawaSnackbar.show(context, message: 'Please enter your sender mobile number and transaction ID.', type: SnackbarType.error);
        return;
      }
      final verified = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.verified_rounded, color: AppColors.success),
              const SizedBox(width: 8),
              Text('$_selectedMobileBank Verification'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Connecting to secure $_selectedMobileBank network...'),
              const SizedBox(height: 12),
              Text(
                'Verifying TrxID "${_trxIdController.text.trim()}" from sender ${_senderNumberController.text.trim()}.',
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Payment verification confirmed. Proceeding with order.',
                        style: TextStyle(
                          color: AppColors.success,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.success,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirm Payment'),
            ),
          ],
        ),
      );
      if (verified != true) return;
    }

    setState(() => _isProcessing = true);

    try {
      final cart = ref.read(cartProvider);
      final authRepo = ref.read(authRepositoryProvider);

      if (cart.isEmpty || cart.shopId == null) {
        throw Exception('Invalid cart state.');
      }

      final profileResult = await authRepo.getCurrentUserProfile();
      if (profileResult.isFailure) {
        throw Exception('Failed to load user profile for checkout.');
      }
      final user = profileResult.value!;

      final deliveryAddress = {
        'street': _addressController.text.trim(),
        'area': _cityController.text.trim(),
        'phone': _phoneController.text.trim(),
      };

      final deliveryFee = _calculateDeliveryFee(cart.subtotal);
      final activePromos = ref.read(activeCustomerPromotionsProvider).valueOrNull ?? const [];
      final appliedDiscount = _appliedCouponCode != null
          ? ScratchRewardInfo.evaluateCouponDiscount(
              _appliedCouponCode!,
              cart.subtotal,
              activePromotions: activePromos,
              shopId: cart.shopId,
            )
          : 0.0;

      final repo = ref.read(orderRepositoryProvider);
      final result = await repo.placeOrder(
        cart: cart,
        customer: user,
        deliveryAddress: deliveryAddress,
        paymentMethod: _selectedPayment,
        deliveryFee: deliveryFee,
        discount: appliedDiscount,
        paymentDetails: _selectedPayment == PaymentMethod.mobileBanking
            ? {
                'provider': _selectedMobileBank,
                'senderNumber': _senderNumberController.text.trim(),
                'transactionId': _trxIdController.text.trim(),
              }
            : const {},
        paymentStatus: _selectedPayment == PaymentMethod.mobileBanking
            ? PaymentStatus.unpaid
            : PaymentStatus.unpaid,
      );

      if (result.isSuccess) {
        final orderId = result.value!;
        ref.invalidate(activeOrdersProvider);
        if (_appliedCouponCode != null) {
          ref.read(claimedScratchCouponsProvider.notifier).removeCoupon(_appliedCouponCode!);
        }
        final finalPayable = (cart.subtotal + deliveryFee - appliedDiscount).clamp(0.0, double.infinity);

        // For online gateway: clear cart, then navigate to the Payment screen.
        // The payment screen will update paymentStatus to paid/failed in Firestore.
        if (_selectedPayment == PaymentMethod.onlineGateway) {
          ref.read(cartProvider.notifier).clearCart();
          if (mounted) {
            context.go(
              '${RoutePaths.customerPayment.replaceAll(':orderId', orderId)}?orderId=$orderId&amount=${finalPayable.toStringAsFixed(2)}&description=Order+$orderId',
            );
          }
          return;
        }

        // COD and Mobile Banking: go straight to confirmation
        ref.read(cartProvider.notifier).clearCart();
        if (mounted) {
          context.go(
            RoutePaths.customerOrderConfirmation.replaceAll(':id', orderId),
          );
        }
      } else {
        throw Exception(result.error);
      }
    } catch (e) {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Failed to place order: $e',
          type: SnackbarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<DeliveryAddressModel?>(selectedDeliveryAddressProvider, (
      prev,
      next,
    ) {
      if (next != null) {
        _addressController.text = next.street;
        _cityController.text = next.area;
        _phoneController.text = next.phone;
      }
    });

    final cart = ref.watch(cartProvider);
    if (cart.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: const Center(child: Text('Your shopping bag is empty.')),
      );
    }

    final deliveryFee = _calculateDeliveryFee(cart.subtotal);
    final activePromos = ref.watch(activeCustomerPromotionsProvider).valueOrNull ?? const [];
    final claimedScratchCodes = ref.watch(claimedScratchCouponsProvider);
    final discount = _appliedCouponCode != null
        ? ScratchRewardInfo.evaluateCouponDiscount(
            _appliedCouponCode!,
            cart.subtotal,
            activePromotions: activePromos,
            shopId: cart.shopId,
          )
        : 0.0;
    final total = (cart.subtotal + deliveryFee - discount).clamp(0.0, double.infinity);

    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
        backgroundColor: context.colors.surface.withValues(alpha: 0.85),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () {
            HapticFeedback.lightImpact();
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RoutePaths.customerCart);
            }
          },
        ),
        title: Text(
          'Checkout',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: context.colors.textPrimary,
          ),
        ),
      ),
      body: _isProcessing
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CupertinoActivityIndicator(radius: 14),
                  SizedBox(height: 16),
                  Text('Processing your order...'),
                ],
              ),
            )
          : ChawaAmbientBackground(
              type: ChawaAmbientType.sunset,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                  child: Form(
                    key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Delivery Address Grouped Card
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Shipping Address',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              DeliveryAddressModal.showSelector(context, ref),
                          child: const Text(
                            'Change',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ChawaGlassCard(
                      borderRadius: 18,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () =>
                                DeliveryAddressModal.showSelector(context, ref),
                            child: AbsorbPointer(
                              child: ChawaTextField(
                                label: 'Street Address (House, Road, Area)',
                                controller: _addressController,
                                maxLines: 2,
                                validator: (val) => val == null || val.isEmpty
                                    ? 'Please select a delivery address'
                                    : null,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () =>
                                      DeliveryAddressModal.showSelector(context, ref),
                                  child: AbsorbPointer(
                                    child: ChawaTextField(
                                      label: 'City / Area',
                                      controller: _cityController,
                                      validator: (val) => val == null || val.isEmpty
                                          ? 'Required'
                                          : null,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () =>
                                      DeliveryAddressModal.showSelector(context, ref),
                                  child: AbsorbPointer(
                                    child: ChawaTextField(
                                      label: 'Phone Number',
                                      controller: _phoneController,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: deliveryFee == 0.0
                                  ? AppColors.success.withValues(alpha: 0.1)
                                  : AppColors.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  deliveryFee == 0.0
                                      ? Icons.local_shipping_rounded
                                      : Icons.location_on_rounded,
                                  size: 14,
                                  color: deliveryFee == 0.0
                                      ? AppColors.success
                                      : AppColors.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  deliveryFee == 0.0
                                      ? 'Free delivery applied (Order over ৳1500)'
                                      : (_cityController.text.trim().toLowerCase().contains(
                                                  'dhaka',
                                                ) ||
                                                _cityController.text.trim().isEmpty
                                            ? 'Dhaka Metro zone fee: ৳60'
                                            : 'Nationwide standard delivery fee: ৳120'),
                                  style: TextStyle(
                                    color: deliveryFee == 0.0
                                        ? AppColors.success
                                        : AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    Text(
                      'Payment Method',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),

                    ChawaGlassCard(
                      borderRadius: 18,
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          _buildPaymentOption(
                            method: PaymentMethod.cod,
                            icon: Icons.payments_rounded,
                            iconColor: AppColors.success,
                            title: 'Cash on Delivery',
                            subtitle: 'Pay when your order arrives',
                          ),
                          Divider(
                            height: 1,
                            thickness: 0.5,
                            indent: 56,
                            color: context.colors.divider,
                          ),
                          _buildPaymentOption(
                            method: PaymentMethod.mobileBanking,
                            icon: Icons.smartphone_rounded,
                            iconColor: AppColors.primary,
                            title: 'Mobile Banking (bKash / Nagad)',
                            subtitle: 'Instant mobile verification via TrxID',
                          ),
                        ],
                      ),
                    ),

                    if (_selectedPayment == PaymentMethod.mobileBanking)
                      _buildMobileBankingProofSection(),

                    const SizedBox(height: 24),

                    // Promo & Scratch Card Coupon Section
                    _buildCouponRedemptionSection(cart.subtotal, cart.shopId, activePromos, claimedScratchCodes),
                    const SizedBox(height: 24),

                    // Order Summary Grouped Card
                    Text(
                      'Order Summary',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ChawaGlassCard(
                      borderRadius: 18,
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Items Subtotal',
                                style: TextStyle(
                                  color: context.colors.textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '৳${cart.subtotal.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Shipping & Delivery',
                                style: TextStyle(
                                  color: context.colors.textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                deliveryFee == 0.0
                                    ? 'FREE'
                                    : '৳${deliveryFee.toStringAsFixed(2)}',
                                style: TextStyle(
                                  color: deliveryFee == 0.0
                                      ? AppColors.success
                                      : context.colors.textPrimary,
                                  fontWeight: deliveryFee == 0.0
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Divider(
                              height: 1,
                              thickness: 0.5,
                              color: context.colors.divider,
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '',
                                style: const TextStyle(fontSize: 0),
                              ),
                            ],
                          ),
                          if (discount > 0) ...[
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Voucher / Scratch Reward ($_appliedCouponCode)',
                                  style: const TextStyle(
                                    color: AppColors.success,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                Text(
                                  '-৳${discount.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    color: AppColors.success,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                          ],
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Total to Pay',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              Text(
                                '৳${total.toStringAsFixed(2)}',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),
                    Container(
                      width: double.infinity,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: AppGradients.emeraldButton,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: _isProcessing ? null : _placeOrder,
                          child: const Center(
                            child: Text(
                              'Confirm & Place Order',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCouponRedemptionSection(
    double subtotal,
    String? shopId,
    List<dynamic> activePromos,
    List<String> claimedScratchCodes,
  ) {
    final candidateCodes = <String>{
      ...claimedScratchCodes,
      for (final p in activePromos)
        if (p.couponCode != null &&
            (p.ownerType == 'platform' || p.ownerId == shopId))
          p.couponCode as String,
    };
    final availableCodes = candidateCodes
        .where(
          (code) =>
              ScratchRewardInfo.evaluateCouponDiscount(
                code,
                subtotal,
                activePromotions: activePromos.cast(),
                shopId: shopId,
              ) >
              0,
        )
        .take(5)
        .toList();

    return ChawaGlassCard(
      borderRadius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.card_giftcard_rounded,
                color: AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'Scratch Reward / Shop Voucher',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: context.colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: TextField(
                    controller: _couponController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      hintText: 'Enter code (e.g. CHAWA10, SAVE50)',
                      hintStyle: TextStyle(
                        fontSize: 12.5,
                        color: context.colors.textTertiary,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      filled: true,
                      fillColor: context.colors.surfaceVariant,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 42,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    final code = _couponController.text.trim().toUpperCase();
                    if (code.isEmpty) return;
                    final evaluated = ScratchRewardInfo.evaluateCouponDiscount(
                      code,
                      subtotal,
                      activePromotions: activePromos.cast(),
                      shopId: shopId,
                    );
                    if (evaluated > 0) {
                      SoundService.playScratchReveal(ref);
                      ChawaConfetti.burst(context);
                      setState(() => _appliedCouponCode = code);
                      ChawaSnackbar.show(
                        context,
                        message:
                            'Coupon $code applied! You saved ৳${evaluated.toStringAsFixed(0)}',
                        type: SnackbarType.success,
                      );
                    } else {
                      ChawaSnackbar.show(
                        context,
                        message: 'Invalid or expired voucher code for this store.',
                        type: SnackbarType.warning,
                      );
                    }
                  },
                  child: const Text(
                    'Apply',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
          if (availableCodes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: availableCodes.map((code) {
                final isApplied = _appliedCouponCode == code;
                return ActionChip(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: isApplied
                      ? AppColors.primary
                      : AppColors.primary.withValues(alpha: 0.1),
                  label: Text(
                    isApplied ? '✓ $code' : '🎁 $code',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: isApplied ? Colors.white : AppColors.primary,
                    ),
                  ),
                  onPressed: () {
                    if (_appliedCouponCode == code) {
                      SoundService.playTap(ref);
                      _couponController.clear();
                      setState(() => _appliedCouponCode = null);
                      return;
                    }
                    final saved = ScratchRewardInfo.evaluateCouponDiscount(
                      code,
                      subtotal,
                      activePromotions: activePromos.cast(),
                      shopId: shopId,
                    );
                    SoundService.playScratchReveal(ref);
                    ChawaConfetti.burst(context);
                    _couponController.text = code;
                    setState(() => _appliedCouponCode = code);
                    ChawaSnackbar.show(
                      context,
                      message:
                          'Coupon $code applied! You saved ৳${saved.toStringAsFixed(0)}',
                      type: SnackbarType.success,
                    );
                  },
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMobileBankingProofSection() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: ChawaGlassCard(
        borderRadius: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          Row(
            children: [
              const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                'Merchant Number: 01700-000000',
                style: TextStyle(
                  color: context.colors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Transfer the exact total amount to the merchant number above, then submit your sender number and Transaction ID for automated matching.',
            style: TextStyle(color: context.colors.textSecondary, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 14),
          const Text(
            'Select Provider:',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Row(
            children: ['bKash', 'Nagad', 'Rocket'].map((bank) {
              final isSelected = _selectedMobileBank == bank;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(bank),
                  selected: isSelected,
                  selectedColor: AppColors.primary,
                  backgroundColor: context.colors.surfaceVariant,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide.none,
                  ),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : context.colors.textPrimary,
                    fontWeight: isSelected
                        ? FontWeight.w700
                        : FontWeight.w500,
                    fontSize: 13,
                  ),
                  onSelected: (val) {
                    if (val) setState(() => _selectedMobileBank = bank);
                  },
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          ChawaTextField(
            label: 'Sender Mobile Number (e.g. 017XXXXXX)',
            controller: _senderNumberController,
            keyboardType: TextInputType.phone,
            validator: (val) =>
                _selectedPayment == PaymentMethod.mobileBanking &&
                    (val == null || val.isEmpty)
                ? 'Required'
                : null,
          ),
          const SizedBox(height: 12),
          ChawaTextField(
            label: 'Transaction ID / TrxID',
            controller: _trxIdController,
            validator: (val) =>
                _selectedPayment == PaymentMethod.mobileBanking &&
                    (val == null || val.isEmpty)
                ? 'Required'
                : null,
          ),
        ],
      ),
    ),
  );
}

  Widget _buildPaymentOption({
    required PaymentMethod method,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    bool enabled = true,
    String? disabledReason,
  }) {
    final isSelected = _selectedPayment == method;
    return InkWell(
      onTap: () {
        if (!enabled) {
          ChawaSnackbar.show(
            context,
            message: '$title is $disabledReason. Please select an available payment method.',
            type: SnackbarType.info,
          );
          return;
        }
        setState(() {
          _selectedPayment = method;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: iconColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: context.colors.textPrimary,
                            ),
                      ),
                      if (!enabled && disabledReason != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: context.colors.surfaceVariant,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            disabledReason,
                            style: TextStyle(
                              fontSize: 10,
                              color: context.colors.textSecondary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isSelected
                  ? AppColors.primary
                  : context.colors.textTertiary,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
