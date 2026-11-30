import 'dart:ui';
import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/route_names.dart';
import '../providers/seller_management_providers.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../core/widgets/app_image.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// C25: Product Management Screen (Apple HIG Polished)
class ProductManagementScreen extends ConsumerWidget {
  const ProductManagementScreen({super.key});

  Future<void> _deleteProduct(
    BuildContext context,
    WidgetRef ref,
    String productId,
  ) async {
    HapticFeedback.lightImpact();
    final choice = await showCupertinoModalPopup<String>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Manage Product'),
        message: const Text(
          'Choose whether to hide this product temporarily from buyers or permanently delete it along with its uploaded photos.',
        ),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(context, 'archive'),
            child: const Text('Archive / Hide Product'),
          ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, 'delete'),
            child: const Text('Delete Permanently'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context, 'cancel'),
          child: const Text('Cancel'),
        ),
      ),
    );

    if (choice == 'archive') {
      final repo = ref.read(productRepositoryProvider);
      final result = await repo.deleteProduct(productId);
      if (result.isSuccess) {
        ref.invalidate(sellerProductsProvider);
        if (context.mounted) {
          ChawaSnackbar.show(context, message: 'Product archived.');
        }
      } else {
        if (context.mounted) {
          ChawaSnackbar.show(
            context,
            message: result.error!,
            type: SnackbarType.error,
          );
        }
      }
    } else if (choice == 'delete') {
      final repo = ref.read(productRepositoryProvider);
      final result = await repo.hardDeleteProduct(productId);
      if (result.isSuccess) {
        ref.invalidate(sellerProductsProvider);
        if (context.mounted) {
          ChawaSnackbar.show(
            context,
            message: 'Product & media deleted permanently.',
            type: SnackbarType.success,
          );
        }
      } else {
        if (context.mounted) {
          ChawaSnackbar.show(
            context,
            message: result.error!,
            type: SnackbarType.error,
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsState = ref.watch(sellerProductsProvider);
    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight + 12;
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 88;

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
                title: Text(
                  'Products',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    letterSpacing: -0.4,
                    color: context.colors.textPrimary,
                  ),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.add_rounded, size: 24),
                    tooltip: 'Post Product',
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      context.push(RoutePaths.sellerAddProduct);
                    },
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          HapticFeedback.lightImpact();
          context.push(RoutePaths.sellerAddProduct);
        },
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text(
          'Post Product',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: productsState.when(
            data: (products) {
              if (products.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.3),
                              width: 1,
                            ),
                          ),
                          child: const Icon(
                            Icons.inventory_2_rounded,
                            size: 40,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'No Products Yet',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                color: context.colors.textPrimary,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Start showcasing your catalog to buyers by adding your first product.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: context.colors.textSecondary,
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            context.push(RoutePaths.sellerAddProduct);
                          },
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text(
                            'Post Your First Product',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: EdgeInsets.only(
                  top: topPadding,
                  bottom: bottomPadding,
                  left: AppSpacing.lg,
                  right: AppSpacing.lg,
                ),
                itemCount: products.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final p = products[index];
                  final hasImage = p.imageAssetIds.isNotEmpty;

                  return Container(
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
                    clipBehavior: Clip.antiAlias,
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.horizontal(
                            left: Radius.circular(17),
                          ),
                          child: Container(
                            width: 94,
                            height: 94,
                            color: context.colors.surfaceVariant,
                            child: hasImage
                                ? AppImage(
                                    p.imageAssetIds.first,
                                    fit: BoxFit.cover,
                                  )
                                : Icon(
                                    Icons.image_not_supported_rounded,
                                    color: context.colors.textTertiary,
                                    size: 32,
                                  ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    letterSpacing: -0.3,
                                    color: context.colors.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '৳${p.price.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (p.stockQuantity > 0
                                            ? AppColors.success
                                            : AppColors.destructive)
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: p.stockQuantity > 0
                                              ? AppColors.success
                                              : AppColors.destructive,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        p.stockQuantity > 0
                                            ? '${p.stockQuantity} in stock'
                                            : 'Out of stock',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: p.stockQuantity > 0
                                              ? AppColors.success
                                              : AppColors.destructive,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.edit_rounded,
                                color: AppColors.primary,
                                size: 20,
                              ),
                              tooltip: 'Edit Product',
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                context.push(
                                  RoutePaths.sellerEditProduct.replaceAll(
                                    ':id',
                                    p.id,
                                  ),
                                );
                              },
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppColors.destructive,
                                size: 20,
                              ),
                              tooltip: 'Delete / Archive',
                              onPressed: () =>
                                  _deleteProduct(context, ref, p.id),
                            ),
                          ],
                        ),
                        const SizedBox(width: 4),
                      ],
                    ),
                  );
                },
              );
            },
            loading: () => const Center(
              child: CupertinoActivityIndicator(radius: 14),
            ),
            error: (err, stack) => Center(
              child: Text(
                'Error: $err',
                style: TextStyle(color: context.colors.textSecondary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
