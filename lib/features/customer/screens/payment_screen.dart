import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/services/mock_payment_gateway_service.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// Payment screen state machine.
enum _PaymentState {
  redirecting, // Animated "redirecting to secure checkout" transition
  form, // Mock card/wallet entry form
  processing, // Spinner while mock service runs
  success, // Success confirmation
  failure, // Failure + retry
}

/// C16: Payment Screen (Mock Hosted Checkout - Apple HIG Polished)
///
/// Pushed from CheckoutScreen when [PaymentMethod.onlineGateway] is selected.
/// Simulates a hosted-checkout redirect experience.
///
/// Route: /customer/payment?orderId=X&amount=Y&description=Z
class PaymentScreen extends ConsumerStatefulWidget {
  final String orderId;
  final double amount;
  final String description;

  const PaymentScreen({
    super.key,
    required this.orderId,
    required this.amount,
    required this.description,
  });

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen>
    with TickerProviderStateMixin {
  _PaymentState _paymentState = _PaymentState.redirecting;

  // Form controllers
  final _cardNumberController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();
  final _cardHolderController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  // Animation controllers
  late AnimationController _pulseController;
  late AnimationController _fadeController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _fadeAnimation;

  // Debug: simulate failure toggle (only visible in debug builds)
  bool _debugSimulateFailure = false;

  // Result from gateway
  String? _errorMessage;
  String? _transactionId;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _pulseAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeOut));

    // Start the "redirecting" phase, then transition to form after 2.2s
    Future.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) {
        setState(() => _paymentState = _PaymentState.form);
        _fadeController.forward();
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _fadeController.dispose();
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _cardHolderController.dispose();
    super.dispose();
  }

  Future<void> _submitPayment() async {
    if (!_formKey.currentState!.validate()) {
      HapticFeedback.vibrate();
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _paymentState = _PaymentState.processing);

    // Apply debug simulate-failure flag before calling service
    if (kDebugMode && _debugSimulateFailure) {
      setMockPaymentSimulateFailure(true);
    }

    final service = ref.read(paymentGatewayServiceProvider);
    final result = await service.processPayment(
      orderId: widget.orderId,
      amount: widget.amount,
      description: widget.description,
    );

    if (!mounted) return;

    if (result.success) {
      HapticFeedback.mediumImpact();
      setState(() {
        _paymentState = _PaymentState.success;
        _transactionId = result.providerTransactionId;
      });
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _paymentState = _PaymentState.failure;
        _errorMessage =
            result.errorMessage ?? 'Payment could not be processed.';
      });
    }
  }

  void _retry() {
    HapticFeedback.lightImpact();
    setState(() {
      _paymentState = _PaymentState.form;
      _errorMessage = null;
    });
  }

  void _goToOrderConfirmation() {
    HapticFeedback.mediumImpact();
    context.go('/customer/order-confirmation/${widget.orderId}');
  }

  void _goBack() {
    HapticFeedback.lightImpact();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RoutePaths.customerCart);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop:
          _paymentState == _PaymentState.redirecting ||
          _paymentState == _PaymentState.form,
      child: Scaffold(
        backgroundColor: context.colors.background,
        extendBodyBehindAppBar: true,
        appBar: _buildAppBar(),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              child: _buildBody(),
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(kToolbarHeight),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              color: context.colors.background.withValues(alpha: 0.82),
              border: Border(
                bottom: BorderSide(
                  color: context.colors.border.withValues(alpha: 0.5),
                  width: 0.5,
                ),
              ),
            ),
            child: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              centerTitle: true,
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      color: AppColors.primary,
                      size: 15,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Secure Checkout',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      letterSpacing: -0.3,
                      color: context.colors.textPrimary,
                    ),
                  ),
                ],
              ),
              leading: (_paymentState == _PaymentState.form)
                  ? IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                      onPressed: _goBack,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_paymentState) {
      case _PaymentState.redirecting:
        return _buildRedirectingState();
      case _PaymentState.form:
        return _buildFormState();
      case _PaymentState.processing:
        return _buildProcessingState();
      case _PaymentState.success:
        return _buildSuccessState();
      case _PaymentState.failure:
        return _buildFailureState();
    }
  }

  // ─── Redirecting state ───

  Widget _buildRedirectingState() {
    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight + 20;

    return Padding(
      padding: EdgeInsets.only(top: topPadding, left: 24, right: 24, bottom: 24),
      child: Center(
        key: const ValueKey('redirecting'),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _pulseAnimation,
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  color: context.colors.primarySurface,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.4),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      blurRadius: 28,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.payments_rounded,
                  color: AppColors.primary,
                  size: 44,
                ),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'Connecting to Secure Gateway...',
              style: TextStyle(
                color: context.colors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Amount: ৳${widget.amount.toStringAsFixed(2)}',
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 32),
            const CupertinoActivityIndicator(radius: 12),
            const SizedBox(height: 16),
            Text(
              'Please wait: establishing encrypted session',
              style: TextStyle(
                color: context.colors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Form state ───

  Widget _buildFormState() {
    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight + 16;
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 24;

    return FadeTransition(
      opacity: _fadeAnimation,
      key: const ValueKey('form'),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.only(
          top: topPadding,
          bottom: bottomPadding,
          left: 20,
          right: 20,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Gateway header
              _buildGatewayHeader(),
              const SizedBox(height: 16),

              // Order summary
              _buildOrderSummary(),
              const SizedBox(height: 20),

              // Card form
              _buildCardForm(),

              // Debug-only toggle
              if (kDebugMode) ...[
                const SizedBox(height: 16),
                _buildDebugToggle(),
              ],

              const SizedBox(height: 28),

              // Pay button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _submitPayment,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.lock_rounded, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Pay ৳${widget.amount.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),
              Center(
                child: Text(
                  'Payments are processed through a mock gateway for testing.\nNo real transaction occurs.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: context.colors.textTertiary,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGatewayHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.primarySurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.25),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.security_rounded,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Chawa Secure Checkout',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Your payment details are encrypted and secure',
                  style: TextStyle(
                    color: context.colors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: context.colors.border.withValues(alpha: 0.6),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Order Total',
            style: TextStyle(
              color: context.colors.textSecondary,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          Text(
            '৳${widget.amount.toStringAsFixed(2)}',
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
              fontSize: 20,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Card Details',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 16,
            letterSpacing: -0.3,
            color: context.colors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        _cardField(
          controller: _cardHolderController,
          label: 'Cardholder Name',
          hint: 'John Doe',
          icon: Icons.person_rounded,
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
          keyboardType: TextInputType.name,
        ),
        const SizedBox(height: 12),
        _cardField(
          controller: _cardNumberController,
          label: 'Card Number',
          hint: '1234 5678 9012 3456',
          icon: Icons.credit_card_rounded,
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Required';
            final digits = v.replaceAll(' ', '');
            if (digits.length < 13 || digits.length > 19) {
              return 'Enter a valid card number';
            }
            return null;
          },
          keyboardType: TextInputType.number,
          maxLength: 19,
          onChanged: (v) {
            final digits = v.replaceAll(' ', '');
            final buffer = StringBuffer();
            for (int i = 0; i < digits.length; i++) {
              if (i > 0 && i % 4 == 0) buffer.write(' ');
              buffer.write(digits[i]);
            }
            final formatted = buffer.toString();
            if (formatted != v) {
              _cardNumberController.value = TextEditingValue(
                text: formatted,
                selection: TextSelection.collapsed(offset: formatted.length),
              );
            }
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _cardField(
                controller: _expiryController,
                label: 'Expiry (MM/YY)',
                hint: '12/28',
                icon: Icons.calendar_today_rounded,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Required';
                  final parts = v.split('/');
                  if (parts.length != 2) return 'Use MM/YY format';
                  return null;
                },
                keyboardType: TextInputType.number,
                maxLength: 5,
                onChanged: (v) {
                  if (v.length == 2 && !v.contains('/')) {
                    _expiryController.value = TextEditingValue(
                      text: '$v/',
                      selection: const TextSelection.collapsed(offset: 3),
                    );
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _cardField(
                controller: _cvvController,
                label: 'CVV',
                hint: '123',
                icon: Icons.lock_rounded,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Required';
                  if (v.length < 3) return 'Invalid CVV';
                  return null;
                },
                keyboardType: TextInputType.number,
                maxLength: 4,
                obscureText: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _cardField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType? keyboardType,
    int? maxLength,
    bool obscureText = false,
    void Function(String)? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      maxLength: maxLength,
      obscureText: obscureText,
      onChanged: onChanged,
      style: TextStyle(
        color: context.colors.textPrimary,
        fontSize: 15,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
        counterText: '',
        filled: true,
        fillColor: context.colors.surface,
        labelStyle: TextStyle(
          color: context.colors.textSecondary,
          fontSize: 14,
        ),
        hintStyle: TextStyle(
          color: context.colors.textTertiary,
          fontSize: 14,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: context.colors.border.withValues(alpha: 0.6),
            width: 0.5,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: context.colors.border.withValues(alpha: 0.6),
            width: 0.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildDebugToggle() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.orange.withValues(alpha: 0.3),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.bug_report_rounded, color: Colors.orange, size: 18),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'QA: Simulate payment failure',
              style: TextStyle(
                color: Colors.orange,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          CupertinoSwitch(
            value: _debugSimulateFailure,
            activeTrackColor: Colors.orange,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              setState(() => _debugSimulateFailure = v);
            },
          ),
        ],
      ),
    );
  }

  // ─── Processing state ───

  Widget _buildProcessingState() {
    return Center(
      key: const ValueKey('processing'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CupertinoActivityIndicator(radius: 18),
            const SizedBox(height: 32),
            Text(
              'Processing Payment...',
              style: TextStyle(
                color: context.colors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '৳${widget.amount.toStringAsFixed(2)}',
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Please do not close this screen',
              style: TextStyle(
                color: context.colors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Success state ───

  Widget _buildSuccessState() {
    return Center(
      key: const ValueKey('success'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                color: AppColors.success.withValues(alpha: 0.12),
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 52,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Payment Successful!',
              style: TextStyle(
                color: context.colors.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '৳${widget.amount.toStringAsFixed(2)} has been processed.',
              style: TextStyle(
                color: context.colors.textSecondary,
                fontSize: 16,
              ),
            ),
            if (_transactionId != null) ...[
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: context.colors.border.withValues(alpha: 0.6),
                    width: 0.5,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      'Transaction Reference',
                      style: TextStyle(
                        color: context.colors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _transactionId!,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'monospace',
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _goToOrderConfirmation,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'View Order',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Failure state ───

  Widget _buildFailureState() {
    return Center(
      key: const ValueKey('failure'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                color: AppColors.destructive.withValues(alpha: 0.12),
                border: Border.all(
                  color: AppColors.destructive.withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                color: AppColors.destructive,
                size: 52,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Payment Failed',
              style: TextStyle(
                color: context.colors.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _errorMessage ?? 'Payment could not be processed.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.colors.textSecondary,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _retry,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Try Again',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _goBack,
              child: Text(
                'Choose Different Payment Method',
                style: TextStyle(
                  color: context.colors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
