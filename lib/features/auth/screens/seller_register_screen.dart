import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/phone_utils.dart';
import '../../../data/repositories/auth_repository.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// S2: Seller Registration Screen (Apple HIG Polished)
class SellerRegisterScreen extends ConsumerStatefulWidget {
  const SellerRegisterScreen({super.key});

  @override
  ConsumerState<SellerRegisterScreen> createState() =>
      _SellerRegisterScreenState();
}

class _SellerRegisterScreenState extends ConsumerState<SellerRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shopNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _facebookController = TextEditingController();
  final _websiteController = TextEditingController();
  final _locationController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _termsAccepted = false;
  bool _isLoading = false;
  String _businessType = 'Individual';

  final _businessTypes = [
    'Individual',
    'Partnership',
    'Limited Company',
    'Other',
  ];

  @override
  void dispose() {
    _shopNameController.dispose();
    _ownerNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _facebookController.dispose();
    _websiteController.dispose();
    _locationController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => context.go(RoutePaths.welcome),
        ),
        title: const Text(
          'Sell on Chawa',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    Text(
                      'Register Your Shop',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Get verified and start selling to trusted, ready-to-buy customers.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: context.colors.textSecondary,
                            letterSpacing: -0.2,
                          ),
                    ),
                    const SizedBox(height: 28),

                    // Section: Shop Details
                    _buildSectionHeader('SHOP DETAILS'),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _shopNameController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Shop Name *',
                        prefixIcon: Icon(Icons.storefront_rounded),
                        hintText: 'e.g. Neon Fashion BD',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Shop name is required';
                        }
                        if (v.trim().length < 3) return 'At least 3 characters';
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),

                    DropdownButtonFormField<String>(
                      initialValue: _businessType,
                      decoration: const InputDecoration(
                        labelText: 'Business Type *',
                        prefixIcon: Icon(Icons.business_center_rounded),
                      ),
                      items: _businessTypes
                          .map((type) => DropdownMenuItem(value: type, child: Text(type)))
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _businessType = v ?? 'Individual'),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    TextFormField(
                      controller: _locationController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Shop Location / Address *',
                        prefixIcon: Icon(Icons.location_on_rounded),
                        hintText: 'Area, City, District',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Location is required';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 28),

                    // Section: Owner & Contact
                    _buildSectionHeader('OWNER & CONTACT'),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _ownerNameController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Owner Full Name *',
                        prefixIcon: Icon(Icons.person_rounded),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Owner name is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),

                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Mobile Number *',
                        prefixIcon: Icon(Icons.phone_rounded),
                        hintText: '01XXXXXXXXX',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Phone is required';
                        }
                        if (PhoneUtils.normalize(v.trim()) == null) {
                          return 'Enter a valid Bangladeshi mobile number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),

                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Email (recommended for recovery)',
                        prefixIcon: Icon(Icons.email_rounded),
                        hintText: 'shop@example.com',
                      ),
                      validator: (v) {
                        if (v != null && v.trim().isNotEmpty) {
                          final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                          if (!emailRegex.hasMatch(v.trim())) {
                            return 'Invalid email format';
                          }
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 28),

                    // Section: Online Presence
                    _buildSectionHeader('ONLINE PRESENCE'),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _facebookController,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Facebook Page Link *',
                        prefixIcon: Icon(Icons.link_rounded),
                        hintText: 'https://facebook.com/yourpage',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Facebook link is required for verification';
                        }
                        if (!v.trim().toLowerCase().contains('facebook.com') &&
                            !v.trim().toLowerCase().contains('fb.com')) {
                          return 'Must be a valid Facebook URL';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),

                    TextFormField(
                      controller: _websiteController,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Website (optional)',
                        prefixIcon: Icon(Icons.language_rounded),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Section: Security
                    _buildSectionHeader('SECURITY CREDENTIALS'),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Password *',
                        prefixIcon: const Icon(Icons.lock_rounded),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            size: 20,
                          ),
                          onPressed: () =>
                              setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.length < 6) {
                          return 'Minimum 6 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),

                    TextFormField(
                      controller: _confirmPasswordController,
                      obscureText: _obscureConfirm,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: 'Confirm Password *',
                        prefixIcon: const Icon(Icons.lock_rounded),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirm
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            size: 20,
                          ),
                          onPressed: () =>
                              setState(() => _obscureConfirm = !_obscureConfirm),
                        ),
                      ),
                      validator: (v) {
                        if (v != _passwordController.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Terms checkbox
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: Checkbox(
                            value: _termsAccepted,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                            onChanged: (v) => setState(() => _termsAccepted = v ?? false),
                            activeColor: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _termsAccepted = !_termsAccepted),
                            child: Text(
                              'I agree to the Chawa Seller Terms of Service, Verification Policy, and Community Standards',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: context.colors.textSecondary,
                                    height: 1.4,
                                  ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Submit Primary Action Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: (_isLoading || !_termsAccepted) ? null : _onSubmit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          shadowColor: AppColors.primary.withValues(alpha: 0.3),
                        ),
                        child: _isLoading
                            ? const CupertinoActivityIndicator(
                                color: Colors.white,
                                radius: 11,
                              )
                            : const Text(
                                'Register as Seller',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    Center(
                      child: TextButton(
                        onPressed: () => context.go(RoutePaths.login),
                        style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                        child: const Text(
                          'Already have a seller account? Log in',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(height: 36),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: context.colors.textSecondary,
      ),
    );
  }

  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_termsAccepted) {
      ChawaSnackbar.show(context, message: 'Please accept the terms', type: SnackbarType.error);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authRepo = ref.read(authRepositoryProvider);
      final phone = _phoneController.text.trim();
      final normalized = PhoneUtils.normalize(phone);
      if (normalized == null) {
        if (mounted) {
          ChawaSnackbar.show(
            context,
            message: 'Invalid phone number',
            type: SnackbarType.error,
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      final existsResult = await authRepo.checkPhoneExists(normalized);
      if (existsResult.isSuccess && existsResult.value == true) {
        if (mounted) {
          ChawaSnackbar.show(
            context,
            message: 'Phone number already registered. Please log in.',
            type: SnackbarType.warning,
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      final result = await authRepo.registerSellerApplicant(
        name: _ownerNameController.text.trim(),
        phone: phone,
        password: _passwordController.text,
        shopName: _shopNameController.text.trim(),
        businessType: _businessType,
        shopAddress: _locationController.text.trim(),
        email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
        facebookPage: _facebookController.text.trim().isEmpty ? null : _facebookController.text.trim(),
        website: _websiteController.text.trim().isEmpty ? null : _websiteController.text.trim(),
      );

      if (result.isSuccess) {
        if (mounted) {
          ChawaSnackbar.show(
            context,
            message: 'Account created! Complete your seller verification next.',
            type: SnackbarType.success,
          );
          context.go(RoutePaths.sellerVerification);
        }
      } else {
        if (mounted) {
          ChawaSnackbar.show(
            context,
            message: result.error ?? 'Registration failed',
            type: SnackbarType.error,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Error: $e',
          type: SnackbarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}

