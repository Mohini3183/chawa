import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/app_image.dart';
import '../../../data/models/product_model.dart';
import '../../../data/repositories/product_repository.dart';
import '../providers/cart_providers.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// Provider to lazily fetch a product for the video feed overlay
final videoProductProvider = FutureProvider.family<ProductModel, String>((
  ref,
  productId,
) async {
  final repo = ref.watch(productRepositoryProvider);
  final result = await repo.getProduct(productId);
  if (result.isFailure) throw Exception(result.error);
  return result.value!;
});

/// C30: Video Product Card & Quick 'Add to Cart' Overlay
class VideoProductCard extends ConsumerWidget {
  final String productId;

  const VideoProductCard({super.key, required this.productId});

  void _showQuickBuySheet(BuildContext context, WidgetRef ref, ProductModel product) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.colors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _QuickBuySheetContent(product: product),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productState = ref.watch(videoProductProvider(productId));

    return productState.when(
      data: (product) {
        final imageUrl = product.primaryImageUrl ??
            (product.imageAssetIds.isNotEmpty ? product.imageAssetIds.first : null);

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Product Thumbnail + Info -> Navigates directly to full product details
              Expanded(
                child: InkWell(
                  onTap: () =>
                      context.push(RoutePaths.productDetails(product.id)),
                  borderRadius: BorderRadius.circular(8),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: AppImage(
                          imageUrl,
                          width: 40,
                          height: 40,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              product.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Text(
                                  '৳${product.finalPrice.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    color: AppColors.primaryLight,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                                if (product.hasDiscount) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    '৳${product.price.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 11,
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Instant Action Pill -> Quick Buy
              Container(
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _showQuickBuySheet(context, ref, product),
                    child: const Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.shopping_bag_outlined,
                            color: Colors.white,
                            size: 14,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Buy',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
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
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (err, stack) => const SizedBox.shrink(),
    );
  }
}

class _QuickBuySheetContent extends ConsumerStatefulWidget {
  final ProductModel product;

  const _QuickBuySheetContent({required this.product});

  @override
  ConsumerState<_QuickBuySheetContent> createState() => _QuickBuySheetContentState();
}

class _QuickBuySheetContentState extends ConsumerState<_QuickBuySheetContent> {
  int _quantity = 1;
  bool _isProcessing = false;

  void _increase() {
    setState(() => _quantity++);
  }

  void _decrease() {
    if (_quantity > 1) {
      setState(() => _quantity--);
    }
  }

  Future<void> _handleAddToCart({bool buyNow = false}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) {
      context.go(RoutePaths.welcome);
      return;
    }

    setState(() => _isProcessing = true);

    try {
      if (buyNow) {
        await ref.read(cartProvider.notifier).clearCart();
      }

      for (int i = 0; i < _quantity; i++) {
        await ref.read(cartProvider.notifier).addItem(widget.product);
      }

      if (mounted) {
        Navigator.pop(context);
        if (buyNow) {
          context.push(RoutePaths.customerCheckout);
        } else {
          ChawaSnackbar.show(
            context,
            message: 'Added $_quantity item(s) to bag! 🛍️',
            type: SnackbarType.success,
          );
        }
      }
    } catch (e) {
      if (e.toString().contains('DIFFERENT_SHOP')) {
        if (mounted) {
          _showShopConflictDialog();
        }
      } else {
        if (mounted) {
          ChawaSnackbar.show(
            context,
            message: 'Failed to add item: $e',
            type: SnackbarType.error,
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showShopConflictDialog() {
    showDialog(
      context: context,
      builder: (dlgContext) => AlertDialog(
        title: const Text('Start a new shopping bag?'),
        content: const Text(
          'Your bag contains items from another store. You can only order from one store at a time.\n\nWould you like to clear your bag and add this item?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.destructive),
            onPressed: () async {
              Navigator.pop(dlgContext);
              await ref.read(cartProvider.notifier).clearCart();
              for (int i = 0; i < _quantity; i++) {
                await ref.read(cartProvider.notifier).addItem(widget.product);
              }
              if (mounted) {
                Navigator.pop(context);
                ChawaSnackbar.show(context, message: 'Cart cleared and added!', type: SnackbarType.success);
              }
            },
            child: const Text('Clear & Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subtotal = widget.product.finalPrice * _quantity;
    final imageUrl = widget.product.primaryImageUrl ??
        (widget.product.imageAssetIds.isNotEmpty ? widget.product.imageAssetIds.first : null);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle pill
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: context.colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Product Header Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AppImage(
                    imageUrl,
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.product.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '৳${widget.product.finalPrice.toStringAsFixed(0)} each',
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 28),

            // Quantity Selector Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Quantity',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: context.colors.surfaceVariant,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: context.colors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove, size: 18),
                        onPressed: _decrease,
                        visualDensity: VisualDensity.compact,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          '$_quantity',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add, size: 18),
                        onPressed: _increase,
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Subtotal Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Subtotal',
                  style: TextStyle(fontSize: 15, color: Colors.grey),
                ),
                Text(
                  '৳${subtotal.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: AppColors.primary, width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _isProcessing ? null : () => _handleAddToCart(buyNow: false),
                    icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                    label: const Text('Add to Bag', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _isProcessing ? null : () => _handleAddToCart(buyNow: true),
                    icon: const Icon(Icons.bolt_rounded, size: 18),
                    label: const Text('Buy Now', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // View Details link
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                context.push(RoutePaths.productDetails(widget.product.id));
              },
              child: const Text('View Full Product Details →', style: TextStyle(fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }
}
