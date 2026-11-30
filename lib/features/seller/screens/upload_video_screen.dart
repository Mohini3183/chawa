import 'dart:ui';
import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/route_names.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/chawa_text_field.dart';
import '../../../core/services/supabase_storage_service.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/video_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/repositories/video_repository.dart';
import '../../../data/repositories/wishlist_repository.dart';
import '../../customer/providers/product_details_provider.dart';
import '../providers/seller_management_providers.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// C28: Upload Video Screen (Polished to Apple HIG)
/// Allows a seller to upload a promotional video to Supabase Storage and link it to an existing product.
class UploadVideoScreen extends ConsumerStatefulWidget {
  const UploadVideoScreen({super.key});

  @override
  ConsumerState<UploadVideoScreen> createState() => _UploadVideoScreenState();
}

class _UploadVideoScreenState extends ConsumerState<UploadVideoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _captionController = TextEditingController();
  final _picker = ImagePicker();

  ProductModel? _selectedProduct;
  bool _isUploading = false;
  bool _isVideoSelected = false;
  XFile? _pickedVideo;

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    try {
      final picked = await _picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(seconds: 60),
      );
      if (picked != null) {
        setState(() {
          _pickedVideo = picked;
          _isVideoSelected = true;
        });
        if (mounted) {
          ChawaSnackbar.show(
            context,
            message: 'Video file selected from gallery.',
            type: SnackbarType.success,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Failed to pick video: $e',
          type: SnackbarType.error,
        );
      }
    }
  }

  Future<void> _uploadVideo() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_isVideoSelected || _pickedVideo == null) {
      ChawaSnackbar.show(
        context,
        message: 'Please select a vertical video reel.',
        type: SnackbarType.error,
      );
      return;
    }

    if (_selectedProduct == null) {
      ChawaSnackbar.show(
        context,
        message: 'Please select a product to link with this reel.',
        type: SnackbarType.error,
      );
      return;
    }

    final shopId = await ref.read(currentShopIdProvider.future);
    if (shopId == null) return;

    setState(() => _isUploading = true);

    try {
      final bytes = await _pickedVideo!.readAsBytes();
      final uploadResult = await ref
          .read(supabaseStorageServiceProvider)
          .uploadVideo(
            bytes: bytes,
            filename: _pickedVideo!.name,
            shopId: shopId,
          );

      if (uploadResult.isFailure) {
        throw Exception(uploadResult.error);
      }

      final videoUrl = uploadResult.value!;
      final thumbnailUrl = _selectedProduct!.primaryImageUrl ??
          videoUrl.replaceAll(
            RegExp(r'\.(mp4|mov|webm)$', caseSensitive: false),
            '.jpg',
          );

      final newVideo = VideoModel(
        id: '',
        shopId: shopId,
        sellerUid: ref.read(authRepositoryProvider).currentUser?.uid ?? '',
        productId: _selectedProduct!.id,
        videoUrl: videoUrl,
        thumbnailUrl: thumbnailUrl,
        caption: _captionController.text.trim(),
        createdAt: DateTime.now(),
      );

      final repo = ref.read(videoRepositoryProvider);
      final result = await repo.createVideo(newVideo);

      if (result.isSuccess) {
        // Automatically link videoUrl directly to the product
        if (_selectedProduct != null) {
          try {
            await ref.read(productRepositoryProvider).updateProduct(
              _selectedProduct!.id,
              {'videoUrl': videoUrl},
            );
            ref.invalidate(productDetailsProvider(_selectedProduct!.id));
            ref.invalidate(sellerProductsProvider);
          } catch (e) {
            debugPrint('Failed to link videoUrl to product document: $e');
          }
        }
        ref.invalidate(sellerVideosProvider);

        // Notify shop followers of new video post
        final user = ref.read(authRepositoryProvider).currentUser;
        ref.read(wishlistRepositoryProvider).notifyShopFollowers(
          shopId: shopId,
          shopName: user?.displayName ?? 'Shop',
          title: 'New video from ${user?.displayName ?? 'Shop'}',
          body: _captionController.text.trim().isNotEmpty
              ? _captionController.text.trim()
              : 'New shoppable video reel posted! Tap to watch.',
          type: 'new_video',
          deepLink: RoutePaths.customerVideoFeed,
        ).ignore();

        if (mounted) {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(RoutePaths.sellerVideos);
          }
          ChawaSnackbar.show(
            context,
            message: 'Video posted successfully!',
            type: SnackbarType.success,
          );
        }
      } else {
        throw Exception(result.error);
      }
    } catch (e) {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Upload failed: $e',
          type: SnackbarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsState = ref.watch(sellerProductsProvider);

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
                'Upload Shoppable Reel',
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
        child: _isUploading
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CupertinoActivityIndicator(radius: 18),
                      const SizedBox(height: 20),
                      Text(
                        'Uploading Shoppable Reel',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Optimizing and uploading to Supabase Storage CDN...\nPlease keep this screen open.',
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
                          // Video Picker Hero Card
                          InkWell(
                            onTap: _pickVideo,
                            borderRadius: BorderRadius.circular(18),
                            child: Container(
                              height: 190,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: _isVideoSelected
                                    ? AppColors.primary.withValues(alpha: 0.08)
                                    : context.colors.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: _isVideoSelected
                                      ? AppColors.primary
                                      : context.colors.border.withValues(alpha: 0.6),
                                  width: _isVideoSelected ? 1.5 : 0.5,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      color: _isVideoSelected
                                          ? AppColors.primary.withValues(alpha: 0.15)
                                          : context.colors.surfaceVariant,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      _isVideoSelected
                                          ? Icons.check_circle_rounded
                                          : Icons.cloud_upload_rounded,
                                      size: 28,
                                      color: _isVideoSelected
                                          ? AppColors.primary
                                          : context.colors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    _isVideoSelected
                                        ? 'Video Reel Ready to Publish'
                                        : 'Tap to select vertical video reel',
                                    style: TextStyle(
                                      color: _isVideoSelected
                                          ? AppColors.primary
                                          : context.colors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _isVideoSelected && _pickedVideo != null
                                        ? _pickedVideo!.name
                                        : 'Up to 60 seconds (MP4, MOV, WebM)',
                                    style: TextStyle(
                                      color: context.colors.textSecondary,
                                      fontSize: 12,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Caption Section
                          Padding(
                            padding: const EdgeInsets.only(left: 4, bottom: 8),
                            child: Text(
                              'CAPTION',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                                color: context.colors.textSecondary,
                              ),
                            ),
                          ),
                          ChawaTextField(
                            label: 'Caption',
                            controller: _captionController,
                            maxLines: 3,
                            hint: 'Describe your product... #chawa #shopping',
                            validator: (val) =>
                                val == null || val.isEmpty ? 'Required' : null,
                          ),
                          const SizedBox(height: 24),

                          // Link Product Section
                          Padding(
                            padding: const EdgeInsets.only(left: 4, bottom: 4),
                            child: Text(
                              'LINKED PRODUCT',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                                color: context.colors.textSecondary,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 4, bottom: 10),
                            child: Text(
                              'Reels must be linked to a product to enable in-feed instant ordering.',
                              style: TextStyle(
                                color: context.colors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ),

                          productsState.when(
                            data: (products) {
                              if (products.isEmpty) {
                                return Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: AppColors.destructive.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: AppColors.destructive.withValues(alpha: 0.3),
                                      width: 0.5,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.warning_amber_rounded,
                                        color: AppColors.destructive,
                                        size: 24,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          'You must add at least one product to your shop before publishing a reel.',
                                          style: TextStyle(
                                            color: AppColors.destructive,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }

                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                decoration: BoxDecoration(
                                  color: context.colors.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: context.colors.border.withValues(alpha: 0.5),
                                    width: 0.5,
                                  ),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButtonFormField<ProductModel>(
                                    decoration: const InputDecoration(
                                      border: InputBorder.none,
                                    ),
                                    hint: Text(
                                      'Select Product to Feature',
                                      style: TextStyle(
                                        color: context.colors.textSecondary,
                                        fontSize: 14,
                                      ),
                                    ),
                                    initialValue: _selectedProduct,
                                    items: products.map((p) {
                                      return DropdownMenuItem(
                                        value: p,
                                        child: Text(
                                          '${p.name} (৳${p.price})',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: context.colors.textPrimary,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      setState(() => _selectedProduct = val);
                                    },
                                    validator: (val) =>
                                        val == null ? 'Please link a product' : null,
                                  ),
                                ),
                              );
                            },
                            loading: () => const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16.0),
                              child: Center(
                                child: CupertinoActivityIndicator(radius: 12),
                              ),
                            ),
                            error: (err, stack) => Text(
                              'Error loading products: $err',
                              style: const TextStyle(color: AppColors.destructive),
                            ),
                          ),

                          const SizedBox(height: 36),

                          // Publish Reel CTA
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: _uploadVideo,
                              icon: const Icon(Icons.arrow_upward_rounded, size: 20),
                              label: const Text(
                                'Publish Reel',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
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
}
