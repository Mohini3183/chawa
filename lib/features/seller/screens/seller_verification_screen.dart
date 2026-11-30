import 'dart:ui';
import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/route_names.dart';
import '../../../core/widgets/chawa_text_field.dart';
import '../../../data/models/seller_verification_model.dart';
import '../../../data/models/enums/verification_status.dart';
import '../../../data/repositories/auth_repository.dart';
import '../providers/seller_providers.dart';
import '../../../data/repositories/seller_repository.dart';
import '../../../core/services/media_service.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// C19: Seller Verification Screen (Polished to Apple HIG)
class SellerVerificationScreen extends ConsumerStatefulWidget {
  const SellerVerificationScreen({super.key});

  @override
  ConsumerState<SellerVerificationScreen> createState() =>
      _SellerVerificationScreenState();
}

class _SellerVerificationScreenState
    extends ConsumerState<SellerVerificationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _shopNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _nidController = TextEditingController();

  XFile? _nidFrontFile;
  Uint8List? _nidFrontBytes;
  XFile? _nidBackFile;
  Uint8List? _nidBackBytes;

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final existing = ref.read(currentSellerVerificationProvider).valueOrNull;
      if (existing != null) {
        _shopNameController.text = existing.shopName;
        _addressController.text = existing.shopAddress;
        _nidController.text = existing.nidNumber;
      }
    });
  }

  @override
  void dispose() {
    _shopNameController.dispose();
    _addressController.dispose();
    _nidController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(bool isFront) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        if (isFront) {
          _nidFrontFile = image;
          _nidFrontBytes = bytes;
        } else {
          _nidBackFile = image;
          _nidBackBytes = bytes;
        }
      });
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'NID ${isFront ? "Front" : "Back"} document selected.',
          type: SnackbarType.success,
        );
      }
    }
  }

  Future<void> _submitApplication() async {
    if (!_formKey.currentState!.validate()) return;

    if (_nidFrontFile == null ||
        _nidBackFile == null ||
        _nidFrontBytes == null ||
        _nidBackBytes == null) {
      ChawaSnackbar.show(
        context,
        message: 'Please upload both front and back photos of your NID.',
        type: SnackbarType.error,
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = ref.read(authRepositoryProvider).currentUser;
      if (user == null) throw Exception('User session expired. Please log in.');

      // Upload images as private/authenticated resources (Rule 3.5 & Rule 27)
      final mediaService = ref.read(mediaServiceProvider);
      final frontRes = await mediaService.uploadBytes(
        _nidFrontBytes!,
        filename: _nidFrontFile!.name,
        folder: 'nids',
        isPrivate: true,
      );
      if (frontRes.isFailure) {
        throw Exception('Failed to upload front NID: ${frontRes.error}');
      }
      final backRes = await mediaService.uploadBytes(
        _nidBackBytes!,
        filename: _nidBackFile!.name,
        folder: 'nids',
        isPrivate: true,
      );
      if (backRes.isFailure) {
        throw Exception('Failed to upload back NID: ${backRes.error}');
      }

      final frontUrl = frontRes.value!.secureUrl;
      final backUrl = backRes.value!.secureUrl;

      final model = SellerVerificationModel(
        uid: user.uid,
        shopName: _shopNameController.text.trim(),
        shopAddress: _addressController.text.trim(),
        nidNumber: _nidController.text.trim(),
        nidFrontImageUrl: frontUrl,
        nidBackImageUrl: backUrl,
        status: VerificationStatus.submitted,
        submittedAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final repo = ref.read(sellerRepositoryProvider);
      final result = await repo.submitVerification(model);

      if (result.isSuccess) {
        ref.invalidate(currentSellerVerificationProvider);
        if (mounted) {
          context.go(RoutePaths.sellerVerificationStatus);
        }
      } else {
        throw Exception(result.error);
      }
    } catch (e) {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Submission failed: $e',
          type: SnackbarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: AppBar(
              backgroundColor: context.colors.surface.withValues(alpha: 0.8),
              elevation: 0,
              centerTitle: true,
              leading: IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 20,
                  color: context.colors.textPrimary,
                ),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(RoutePaths.sellerDashboard);
                  }
                },
              ),
              title: Text(
                'Seller Verification',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                  color: context.colors.textPrimary,
                ),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(0.5),
                child: Container(
                  color: context.colors.border.withValues(alpha: 0.5),
                  height: 0.5,
                ),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: true,
        bottom: false,
        child: _isSubmitting
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CupertinoActivityIndicator(radius: 18),
                      const SizedBox(height: 20),
                      Text(
                        'Submitting Verification Dossier',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Encrypting and securing identity documents...\nPlease wait a moment.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: context.colors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.md,
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Trust & Guidelines Callout Card
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.25),
                                width: 0.5,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.verified_user_rounded,
                                    color: AppColors.primary,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Verified Shop Guarantee',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.2,
                                          color: context.colors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'To ensure safety and build customer trust, every merchant undergoes physical ground verification by our local team before receiving the verified badge.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: context.colors.textSecondary,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 26),

                          // Section: Shop Details
                          Padding(
                            padding: const EdgeInsets.only(left: 4, bottom: 10),
                            child: Text(
                              'SHOP DETAILS',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                                color: context.colors.textSecondary,
                              ),
                            ),
                          ),
                          ChawaTextField(
                            label: 'Business / Shop Name',
                            controller: _shopNameController,
                            hint: 'e.g., Dhaka Organic Hub',
                            validator: (val) =>
                                val == null || val.isEmpty ? 'Required' : null,
                          ),
                          const SizedBox(height: 14),
                          ChawaTextField(
                            label: 'Physical Shop Address',
                            controller: _addressController,
                            maxLines: 3,
                            hint: 'Floor, building number, road, area, city',
                            validator: (val) =>
                                val == null || val.isEmpty ? 'Required' : null,
                          ),
                          const SizedBox(height: 26),

                          // Section: Identity Verification
                          Padding(
                            padding: const EdgeInsets.only(left: 4, bottom: 10),
                            child: Text(
                              'IDENTITY VERIFICATION',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                                color: context.colors.textSecondary,
                              ),
                            ),
                          ),
                          ChawaTextField(
                            label: 'National ID Number',
                            controller: _nidController,
                            keyboardType: TextInputType.number,
                            hint: '10 or 17 digit NID number',
                            validator: (val) =>
                                val == null || val.isEmpty ? 'Required' : null,
                          ),
                          const SizedBox(height: 16),

                          // NID Upload Dual Slots
                          Row(
                            children: [
                              Expanded(
                                child: _buildImageUpload(
                                  title: 'NID Front Photo',
                                  file: _nidFrontFile,
                                  onTap: () => _pickImage(true),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: _buildImageUpload(
                                  title: 'NID Back Photo',
                                  file: _nidBackFile,
                                  onTap: () => _pickImage(false),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 36),

                          // Submit CTA Button
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _submitApplication,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                'Submit Verification Dossier',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildImageUpload({
    required String title,
    XFile? file,
    required VoidCallback onTap,
  }) {
    final isSelected = file != null;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 130,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.08)
              : context.colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : context.colors.border.withValues(alpha: 0.5),
            width: isSelected ? 1.5 : 0.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary.withValues(alpha: 0.15)
                    : context.colors.surfaceVariant,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isSelected ? Icons.check_circle_rounded : Icons.camera_alt_rounded,
                color: isSelected ? AppColors.primary : context.colors.textSecondary,
                size: 22,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? AppColors.primary : context.colors.textPrimary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                fontSize: 13,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              isSelected ? 'Photo uploaded' : 'Tap to upload',
              style: TextStyle(
                color: context.colors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
