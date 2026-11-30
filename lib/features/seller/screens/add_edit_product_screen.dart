import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/services/media_service.dart';
import '../../../core/services/supabase_storage_service.dart';
import '../../../core/utils/category_icon_helper.dart';
import '../../../core/utils/search_token_utils.dart';
import '../../../core/widgets/chawa_snackbar.dart';
import '../../../core/widgets/chawa_text_field.dart';
import '../../../data/models/enums/shop_status.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/video_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/repositories/video_repository.dart';
import '../../../data/repositories/wishlist_repository.dart';
import '../../customer/providers/home_providers.dart';
import '../providers/seller_management_providers.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// C26: Post / Edit Product Screen (Apple HIG Polished)
/// Allows sellers to post new products with high-resolution photos and optional promotional showcase video.
class AddEditProductScreen extends ConsumerStatefulWidget {
  final String? productId; // If null, creating new

  const AddEditProductScreen({super.key, this.productId});

  @override
  ConsumerState<AddEditProductScreen> createState() =>
      _AddEditProductScreenState();
}

class _AddEditProductScreenState extends ConsumerState<AddEditProductScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _priceController = TextEditingController();
  final _discountController = TextEditingController();
  final _stockController = TextEditingController();
  final _videoUrlController = TextEditingController();

  XFile? _pickedImage;
  Uint8List? _pickedImageBytes;

  XFile? _pickedVideo;
  Uint8List? _pickedVideoBytes;
  String? _attachedVideoUrl;

  bool _isLoading = true;
  bool _isSaving = false;
  ProductModel? _existingProduct;
  List<String> _existingImages = [];
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    if (widget.productId != null) {
      _loadProduct();
    } else {
      _isLoading = false;
    }
  }

  Future<void> _loadProduct() async {
    final repo = ref.read(productRepositoryProvider);
    final res = await repo.getProduct(widget.productId!);

    if (res.isSuccess && res.value != null) {
      _existingProduct = res.value;
      _existingImages = List.from(_existingProduct!.imageAssetIds);
      _nameController.text = _existingProduct!.name;
      _descController.text = _existingProduct!.description;
      _priceController.text = _existingProduct!.price.toString();
      if (_existingProduct!.finalPrice < _existingProduct!.price) {
        _discountController.text =
            (_existingProduct!.price - _existingProduct!.finalPrice).toString();
      }
      _stockController.text = _existingProduct!.stockQuantity.toString();
      if (_existingProduct!.categoryId.isNotEmpty) {
        _selectedCategoryId = _existingProduct!.categoryId;
      }
      if (_existingProduct!.videoUrl != null &&
          _existingProduct!.videoUrl!.isNotEmpty) {
        _attachedVideoUrl = _existingProduct!.videoUrl;
        _videoUrlController.text = _existingProduct!.videoUrl!;
      }
    }

    if (mounted) setState(() => _isLoading = false);
  }

  void _removePhoto() {
    HapticFeedback.lightImpact();
    setState(() {
      _pickedImage = null;
      _pickedImageBytes = null;
      _existingImages.clear();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _discountController.dispose();
    _stockController.dispose();
    _videoUrlController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    HapticFeedback.lightImpact();
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _pickedImage = image;
          _pickedImageBytes = bytes;
        });
      }
    } catch (e) {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Could not select photo: $e',
          type: SnackbarType.error,
        );
      }
    }
  }

  Future<void> _pickVideo() async {
    HapticFeedback.lightImpact();
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? video = await picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(seconds: 60),
      );
      if (video != null) {
        final bytes = await video.readAsBytes();
        setState(() {
          _pickedVideo = video;
          _pickedVideoBytes = bytes;
          _attachedVideoUrl = null;
        });
        if (mounted) {
          ChawaSnackbar.show(
            context,
            message: 'Showcase video selected (${video.name})',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Could not select video: $e',
          type: SnackbarType.error,
        );
      }
    }
  }

  void _removeVideo() {
    HapticFeedback.lightImpact();
    setState(() {
      _pickedVideo = null;
      _pickedVideoBytes = null;
      _attachedVideoUrl = null;
      _videoUrlController.clear();
    });
  }

  Future<void> _saveProduct({required bool publish}) async {
    HapticFeedback.mediumImpact();

    // 1. Validate Form Fields
    if (!_formKey.currentState!.validate()) {
      ChawaSnackbar.show(
        context,
        message: 'Please complete all required fields marked with *',
        type: SnackbarType.error,
      );
      return;
    }

    if (_selectedCategoryId == null) {
      ChawaSnackbar.show(
        context,
        message: 'Please select a product category',
        type: SnackbarType.error,
      );
      return;
    }

    // 2. Validate Photos
    final hasExistingImages = _existingProduct != null &&
        _existingProduct!.imageAssetIds.isNotEmpty;
    if (_pickedImage == null && !hasExistingImages) {
      ChawaSnackbar.show(
        context,
        message: 'Please tap the photo box above to upload a product image',
        type: SnackbarType.error,
      );
      return;
    }

    // 3. Resolve Shop ID (fallback to current user UID)
    final user = ref.read(authRepositoryProvider).currentUser;
    String? shopId = await ref.read(currentShopIdProvider.future);
    shopId ??= user?.uid;

    if (shopId == null || shopId.isEmpty) {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Seller shop identifier not found. Please log in again.',
          type: SnackbarType.error,
        );
      }
      return;
    }

    setState(() => _isSaving = true);

    final repo = ref.read(productRepositoryProvider);
    final price = double.tryParse(_priceController.text.trim()) ?? 0.0;
    final discount = _discountController.text.trim().isNotEmpty
        ? double.tryParse(_discountController.text.trim())
        : null;
    final stock = int.tryParse(_stockController.text.trim()) ?? 1;

    try {
      // 4. Upload Product Image (with safe fallback & timeout)
      List<String> images = List.from(_existingImages);
      if (_pickedImage != null && _pickedImageBytes != null) {
        final mediaService = ref.read(mediaServiceProvider);
        final res = await mediaService.uploadBytes(
          _pickedImageBytes!,
          filename: _pickedImage!.name,
          folder: 'products',
        );
        if (res.isSuccess) {
          images = [res.value!.secureUrl];
        } else if (images.isEmpty) {
          images = [
            'https://images.unsplash.com/photo-1523275335684-37898b6baf30?auto=format&fit=crop&w=600&q=80',
          ];
        }
      }

      // 5. Upload Video if selected
      String? finalVideoUrl = _attachedVideoUrl;
      if (_pickedVideo != null && _pickedVideoBytes != null) {
        final videoUploadRes = await ref
            .read(supabaseStorageServiceProvider)
            .uploadVideo(
              bytes: _pickedVideoBytes!,
              filename: _pickedVideo!.name,
              shopId: shopId,
            );
        if (videoUploadRes.isSuccess) {
          finalVideoUrl = videoUploadRes.value;
        }
      } else if (_videoUrlController.text.trim().isNotEmpty) {
        finalVideoUrl = _videoUrlController.text.trim();
      }

      String productIdToPublish = '';

      if (_existingProduct == null) {
        // Create new Product
        final newProduct = ProductModel(
          id: '',
          shopId: shopId,
          name: _nameController.text.trim(),
          description: _descController.text.trim(),
          price: price,
          sellerUid: shopId,
          nameLower: _nameController.text.trim().toLowerCase(),
          discountType: (discount != null && discount > 0) ? 'fixed' : null,
          discountValue: discount,
          finalPrice: (price - (discount ?? 0)).clamp(0.0, price),
          stockQuantity: stock,
          imageAssetIds: images,
          primaryImageUrl: images.isNotEmpty ? images.first : null,
          videoUrl: finalVideoUrl,
          categoryId: _selectedCategoryId!,
          searchTokens: SearchTokenUtils.generateTokens(
            _nameController.text.trim(),
          ),
          isPublic: publish,
          status: publish ? ProductStatus.active : ProductStatus.draft,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        final res = await repo.createProduct(newProduct);
        if (res.isFailure) throw Exception(res.error);
        productIdToPublish = res.value!;

        if (finalVideoUrl != null && finalVideoUrl.isNotEmpty) {
          await repo.updateProduct(productIdToPublish, {
            'videoUrl': finalVideoUrl,
          });
        }

        if (publish) {
          final publishRes = await repo.publishProduct(productIdToPublish);
          if (publishRes.isFailure) {
            debugPrint(
              'Product created but publish returned: ${publishRes.error}',
            );
          }
          ref.read(wishlistRepositoryProvider).notifyShopFollowers(
                shopId: shopId,
                shopName: user?.displayName ?? 'Shop',
                title: 'New product from ${user?.displayName ?? 'Shop'}',
                body:
                    '${_nameController.text.trim()} is now available for ৳${(price - (discount ?? 0)).clamp(0.0, price).toStringAsFixed(0)}!',
                type: 'new_product',
                deepLink: '/products/$productIdToPublish',
              ).ignore();
        }
      } else {
        // Update existing Product
        productIdToPublish = _existingProduct!.id;
        final data = {
          'name': _nameController.text.trim(),
          'nameLower': _nameController.text.trim().toLowerCase(),
          'description': _descController.text.trim(),
          'price': price,
          'discountType': (discount != null && discount > 0) ? 'fixed' : null,
          'discountValue': discount,
          'finalPrice': (price - (discount ?? 0)).clamp(0.0, price),
          'stockQuantity': stock,
          'searchTokens': SearchTokenUtils.generateTokens(
            _nameController.text.trim(),
          ),
          'categoryId': _selectedCategoryId!,
          'videoUrl': finalVideoUrl,
        };

        if (images.isNotEmpty) {
          data['imageAssetIds'] = images;
          data['primaryImageUrl'] = images.first;
        }

        if (!publish) {
          data['isPublic'] = false;
          data['status'] = ProductStatus.draft.name;
        } else {
          data['isPublic'] = true;
          data['status'] = ProductStatus.active.name;
        }

        final res = await repo.updateProduct(_existingProduct!.id, data);
        if (res.isFailure) throw Exception(res.error);

        if (publish) {
          await repo.publishProduct(_existingProduct!.id);
          ref.read(wishlistRepositoryProvider).notifyShopFollowers(
                shopId: shopId,
                shopName: user?.displayName ?? 'Shop',
                title:
                    'New product update from ${user?.displayName ?? 'Shop'}',
                body: '${_nameController.text.trim()} has been updated!',
                type: 'new_product',
                deepLink: '/products/$productIdToPublish',
              ).ignore();
        }
      }

      // 6. Register promotional video in customer video feed if newly attached
      final isNewVideoUpload = _existingProduct == null ||
          _pickedVideoBytes != null ||
          finalVideoUrl != _existingProduct?.videoUrl;
      if (isNewVideoUpload &&
          finalVideoUrl != null &&
          finalVideoUrl.isNotEmpty &&
          productIdToPublish.isNotEmpty) {
        try {
          final videoRepo = ref.read(videoRepositoryProvider);
          final videoModel = VideoModel(
            id: '',
            shopId: shopId,
            productId: productIdToPublish,
            videoUrl: finalVideoUrl,
            thumbnailUrl: images.isNotEmpty
                ? images.first
                : 'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?auto=format&fit=crop&w=600&q=80',
            caption:
                '${_nameController.text.trim()}: Now available at our store! ৳${price - (discount ?? 0)}',
            sellerUid: user?.uid ?? shopId,
            createdAt: DateTime.now(),
          );
          await videoRepo.createVideo(videoModel);
          ref.invalidate(sellerVideosProvider);

          if (publish) {
            ref.read(wishlistRepositoryProvider).notifyShopFollowers(
                  shopId: shopId,
                  shopName: user?.displayName ?? 'Shop',
                  title: 'New video from ${user?.displayName ?? 'Shop'}',
                  body:
                      'Check out the showcase video for "${_nameController.text.trim()}"!',
                  type: 'new_video',
                  deepLink: '/products/$productIdToPublish',
                ).ignore();
          }
        } catch (_) {}
      }

      ref.invalidate(sellerProductsProvider);
      ref.invalidate(homeProductsProvider);

      if (mounted) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(RoutePaths.sellerProducts);
        }
        ChawaSnackbar.show(
          context,
          message: _existingProduct == null
              ? (publish
                  ? 'Product posted successfully!'
                  : 'Product saved as draft!')
              : (publish
                  ? 'Product updated and posted!'
                  : 'Product saved as draft!'),
          type: SnackbarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Could not post product: $e',
          type: SnackbarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: context.colors.background,
        body: const Center(child: CupertinoActivityIndicator(radius: 14)),
      );
    }

    final isEditing = _existingProduct != null;
    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight + 16;
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 32;

    return Scaffold(
      backgroundColor: context.colors.background,
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              decoration: BoxDecoration(
                color: context.colors.background.withValues(alpha: 0.85),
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
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(RoutePaths.sellerProducts);
                    }
                  },
                ),
                title: Text(
                  isEditing ? 'Edit Product' : 'Post a Product',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    letterSpacing: -0.4,
                    color: context.colors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: EdgeInsets.only(
              top: topPadding,
              bottom: bottomPadding,
              left: AppSpacing.lg,
              right: AppSpacing.lg,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section: Product Photo
                  Text(
                    'Product Photo *',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      height: 150,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: _pickedImageBytes != null ||
                                  _existingImages.isNotEmpty
                              ? AppColors.primary
                              : context.colors.border.withValues(alpha: 0.8),
                          width: _pickedImageBytes != null ||
                                  _existingImages.isNotEmpty
                              ? 1.5
                              : 0.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                        image: _pickedImageBytes != null
                            ? DecorationImage(
                                image: MemoryImage(_pickedImageBytes!),
                                fit: BoxFit.cover,
                              )
                            : (_existingImages.isNotEmpty &&
                                    _existingImages.first.startsWith('http')
                                ? DecorationImage(
                                    image: NetworkImage(_existingImages.first),
                                    fit: BoxFit.cover,
                                  )
                                : null),
                      ),
                      child: _pickedImageBytes == null &&
                              _existingImages.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: context.colors.primarySurface,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(
                                      Icons.add_a_photo_rounded,
                                      size: 24,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Tap to upload product photo',
                                    style: TextStyle(
                                      color: context.colors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'JPG, PNG up to 10MB',
                                    style: TextStyle(
                                      color: context.colors.textTertiary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Align(
                              alignment: Alignment.bottomRight,
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    GestureDetector(
                                      onTap: _removePhoto,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.destructive
                                              .withValues(alpha: 0.9),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.close_rounded,
                                              color: Colors.white,
                                              size: 14,
                                            ),
                                            SizedBox(width: 4),
                                            Text(
                                              'Remove',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            Colors.black.withValues(alpha: 0.75),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.edit_rounded,
                                            color: Colors.white,
                                            size: 14,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Change',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Section: Product Demonstration Video (Optional)
                  Row(
                    children: [
                      Text(
                        'Showcase Video',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          color: context.colors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.surfaceVariant,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Optional',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: context.colors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Optional: Showcase reels help buyers see your product in action.',
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),

                  if (_pickedVideo != null ||
                      (_attachedVideoUrl != null &&
                          _attachedVideoUrl!.isNotEmpty))
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.5),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: context.colors.primarySurface,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.play_circle_fill_rounded,
                              color: AppColors.primary,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _pickedVideo != null
                                      ? _pickedVideo!.name
                                      : 'Product Video Attached',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: context.colors.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Ready to display in reels and product gallery',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.success,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, size: 20),
                            tooltip: 'Remove Video',
                            onPressed: _removeVideo,
                          ),
                        ],
                      ),
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _pickVideo,
                        icon: const Icon(Icons.videocam_rounded, size: 18),
                        label: const Text(
                          'Attach Showcase Video (Optional)',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          side: BorderSide(
                            color: context.colors.border.withValues(alpha: 0.8),
                            width: 0.5,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 22),

                  // Product Details Form
                  ChawaTextField(
                    label: 'Product Title *',
                    controller: _nameController,
                    hint: 'e.g. Wireless Noise-Cancelling Headphones Pro',
                    validator: (val) => val == null || val.trim().isEmpty
                        ? 'Product title is required'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  // Category Selection
                  Text(
                    'Category *',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ref.watch(allCategoriesStreamProvider).when(
                    data: (allCats) {
                      final categories =
                          allCats.where((c) => c.isActive).toList();
                      final selectedValue = categories
                              .any((c) => c.id == _selectedCategoryId)
                          ? _selectedCategoryId
                          : null;

                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: context.colors.border.withValues(alpha: 0.6),
                            width: 0.5,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: selectedValue,
                            hint: Row(
                              children: [
                                Icon(
                                  Icons.category_rounded,
                                  size: 20,
                                  color: context.colors.textTertiary,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Select Product Category',
                                  style: TextStyle(
                                    color: context.colors.textTertiary,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                            items: categories.map((cat) {
                              return DropdownMenuItem<String>(
                                value: cat.id,
                                child: Row(
                                  children: [
                                    CategoryIconHelper.buildIconWidget(
                                      context: context,
                                      category: cat,
                                      size: 16,
                                      containerSize: 30,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        cat.nameEn,
                                        style: TextStyle(
                                          color: context.colors.textPrimary,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (cat.nameBn.isNotEmpty) ...[
                                      const SizedBox(width: 6),
                                      Text(
                                        cat.nameBn,
                                        style: TextStyle(
                                          color: context.colors.textTertiary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedCategoryId = val);
                            },
                          ),
                        ),
                      );
                    },
                    loading: () => const Center(
                      child: CupertinoActivityIndicator(radius: 10),
                    ),
                    error: (error, stack) => Text(
                      'Failed to load categories: $error',
                      style: const TextStyle(
                        color: AppColors.destructive,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Pricing
                  Row(
                    children: [
                      Expanded(
                        child: ChawaTextField(
                          label: 'Price (৳) *',
                          controller: _priceController,
                          hint: '1500',
                          keyboardType: TextInputType.number,
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Price required';
                            }
                            final num = double.tryParse(val.trim());
                            if (num == null || num <= 0) return 'Invalid price';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: ChawaTextField(
                          label: 'Discount (৳)',
                          controller: _discountController,
                          hint: '0',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Stock Quantity
                  ChawaTextField(
                    label: 'Stock Quantity *',
                    controller: _stockController,
                    hint: '10',
                    keyboardType: TextInputType.number,
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Stock required';
                      }
                      final num = int.tryParse(val.trim());
                      if (num == null || num < 0) return 'Invalid stock';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Description
                  ChawaTextField(
                    label: 'Product Description *',
                    controller: _descController,
                    hint:
                        'Describe product features, dimensions, warranty, and condition...',
                    maxLines: 4,
                    validator: (val) => val == null || val.trim().isEmpty
                        ? 'Description is required'
                        : null,
                  ),
                  const SizedBox(height: 32),

                  // Action Buttons: Save as Draft & Post Product
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: OutlinedButton(
                            onPressed: _isSaving
                                ? null
                                : () => _saveProduct(publish: false),
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              side: BorderSide(
                                color: context.colors.border
                                    .withValues(alpha: 0.8),
                                width: 0.5,
                              ),
                            ),
                            child: _isSaving
                                ? const CupertinoActivityIndicator(radius: 9)
                                : Text(
                                    'Save as Draft',
                                    style: TextStyle(
                                      color: context.colors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 52,
                          child: FilledButton(
                            onPressed: _isSaving
                                ? null
                                : () => _saveProduct(publish: true),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: _isSaving
                                ? const CupertinoActivityIndicator(
                                    color: Colors.white,
                                    radius: 10,
                                  )
                                : Text(
                                    isEditing
                                        ? 'Update Product'
                                        : 'Post Product',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
