import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../core/services/media_service.dart';
import '../../../core/widgets/app_image.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// S3: Rider Registration Screen (Apple HIG Polished)
class RiderRegisterScreen extends ConsumerStatefulWidget {
  const RiderRegisterScreen({super.key});

  @override
  ConsumerState<RiderRegisterScreen> createState() => _RiderRegisterScreenState();
}

class _RiderRegisterScreenState extends ConsumerState<RiderRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _nidController = TextEditingController();
  final _vehicleRegController = TextEditingController();
  final _workingZoneController = TextEditingController();
  final _emergencyContactController = TextEditingController();

  String _vehicleType = 'bicycle';
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _termsAccepted = false;
  bool _isLoading = false;

  XFile? _nidFrontFile;
  XFile? _nidBackFile;
  List<int>? _nidFrontBytes;
  List<int>? _nidBackBytes;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _nidController.dispose();
    _vehicleRegController.dispose();
    _workingZoneController.dispose();
    _emergencyContactController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(bool isFront) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        if (isFront) {
          _nidFrontFile = picked;
          _nidFrontBytes = bytes;
        } else {
          _nidBackFile = picked;
          _nidBackBytes = bytes;
        }
      });
    }
  }

  Widget _buildImagePicker(String label, bool isFront) {
    final file = isFront ? _nidFrontFile : _nidBackFile;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: context.colors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _pickImage(isFront),
          child: Container(
            height: 130,
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.04)
                  : Colors.black.withValues(alpha: 0.02),
              border: Border.all(
                color: file != null
                    ? AppColors.primary.withValues(alpha: 0.5)
                    : context.colors.border.withValues(alpha: 0.6),
                width: 1,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: file != null
                ? Stack(
                    children: [
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: kIsWeb
                              ? AppImage(file.path, fit: BoxFit.cover)
                              : Image.file(File(file.path), fit: BoxFit.cover),
                        ),
                      ),
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle_rounded, size: 14, color: Colors.greenAccent),
                              SizedBox(width: 4),
                              Text(
                                'Uploaded',
                                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.cloud_upload_rounded,
                          size: 28,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tap to capture or upload',
                        style: TextStyle(
                          color: context.colors.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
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
          'Become a Rider',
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
                      'Join Chawa Fleet',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Deliver orders locally with flexible hours and guaranteed payouts.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: context.colors.textSecondary,
                            letterSpacing: -0.2,
                          ),
                    ),
                    const SizedBox(height: 28),

                    // Section: Personal Details
                    _buildSectionHeader('PERSONAL DETAILS'),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Full Legal Name *',
                        prefixIcon: Icon(Icons.person_rounded),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: AppSpacing.md),

                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Mobile Number *',
                        prefixIcon: Icon(Icons.phone_rounded),
                        prefixText: '+880 ',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: AppSpacing.md),

                    TextFormField(
                      controller: _emergencyContactController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Emergency Contact Phone *',
                        prefixIcon: Icon(Icons.contact_phone_rounded),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),

                    const SizedBox(height: 28),

                    // Section: Vehicle & Zone
                    _buildSectionHeader('VEHICLE & DELIVERY ZONE'),
                    const SizedBox(height: 12),

                    DropdownButtonFormField<String>(
                      initialValue: _vehicleType,
                      decoration: const InputDecoration(
                        labelText: 'Vehicle Type *',
                        prefixIcon: Icon(Icons.two_wheeler_rounded),
                      ),
                      items: [
                        {'val': 'bicycle', 'label': 'Bicycle'},
                        {'val': 'motorcycle', 'label': 'Motorcycle'},
                        {'val': 'walking', 'label': 'Walking'},
                      ].map((item) {
                        return DropdownMenuItem(
                          value: item['val']!,
                          child: Text(item['label']!),
                        );
                      }).toList(),
                      onChanged: (v) => setState(() => _vehicleType = v!),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    TextFormField(
                      controller: _vehicleRegController,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Vehicle Registration (Optional)',
                        prefixIcon: Icon(Icons.directions_bike_rounded),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    TextFormField(
                      controller: _workingZoneController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Preferred Working Zone / Area *',
                        prefixIcon: Icon(Icons.location_on_rounded),
                        hintText: 'e.g. Dhanmondi, Mohammadpur',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),

                    const SizedBox(height: 28),

                    // Section: NID Documents
                    _buildSectionHeader('NATIONAL ID (NID) VERIFICATION'),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _nidController,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'NID Number *',
                        prefixIcon: Icon(Icons.badge_rounded),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: AppSpacing.md),

                    _buildImagePicker('NID Front Side *', true),
                    const SizedBox(height: AppSpacing.md),
                    _buildImagePicker('NID Back Side *', false),

                    const SizedBox(height: 28),

                    // Section: Security
                    _buildSectionHeader('ACCOUNT SECURITY'),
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
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      validator: (v) => (v == null || v.length < 6) ? 'At least 6 characters' : null,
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
                          onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                        ),
                      ),
                      validator: (v) =>
                          v != _passwordController.text ? 'Passwords do not match' : null,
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
                              'I agree to the Chawa Rider Delivery Terms, Safety Guidelines, and Code of Conduct',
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

                    // Submit Action Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isLoading || !_termsAccepted ? null : _handleRegister,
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
                                'Register as Rider',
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
                          'Already have a rider account? Log in',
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

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;
    if (_nidFrontBytes == null || _nidBackBytes == null) {
      ChawaSnackbar.show(
        context,
        message: 'Please upload both sides of NID',
        type: SnackbarType.error,
      );
      return;
    }

    setState(() => _isLoading = true);

    final authRepo = ref.read(authRepositoryProvider);
    final mediaService = ref.read(mediaServiceProvider);

    final result = await authRepo.registerRider(
      mediaService,
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      password: _passwordController.text,
      nidNumber: _nidController.text.trim(),
      nidFrontBytes: _nidFrontBytes!,
      nidBackBytes: _nidBackBytes!,
      nidFrontFilename: _nidFrontFile!.name,
      nidBackFilename: _nidBackFile!.name,
      vehicleType: _vehicleType,
      vehicleRegistration: _vehicleRegController.text.trim(),
      workingZone: _workingZoneController.text.trim(),
      emergencyContact: _emergencyContactController.text.trim(),
    );

    if (mounted) {
      setState(() => _isLoading = false);

      if (result.isFailure) {
        ChawaSnackbar.show(
          context,
          message: result.error ?? 'Registration failed',
          type: SnackbarType.error,
        );
      } else {
        ChawaSnackbar.show(
          context,
          message: 'Rider application submitted!',
          type: SnackbarType.success,
        );
        context.go(RoutePaths.riderDashboard);
      }
    }
  }
}

