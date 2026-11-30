import 'dart:ui';
import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../data/models/product_model.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../core/widgets/app_image.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// Provider for the shop's product stream
final shopInventoryProvider =
    StreamProvider.autoDispose<List<ProductModel>>((ref) {
  final repo = ref.read(productRepositoryProvider);
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return Stream.value([]);
  return repo.streamShopProducts(uid);
});

/// S11: Inventory Management Screen (Apple HIG Polished)
/// Displays filterable/sortable stock list with inline quick-adjust and low-stock indicators.
class SellerInventoryScreen extends ConsumerStatefulWidget {
  const SellerInventoryScreen({super.key});

  @override
  ConsumerState<SellerInventoryScreen> createState() =>
      _SellerInventoryScreenState();
}

class _SellerInventoryScreenState
    extends ConsumerState<SellerInventoryScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _filter = 'all'; // all, low_stock, out_of_stock, active, inactive

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _updateStock(ProductModel product, int newStock) async {
    if (newStock < 0) return;
    HapticFeedback.lightImpact();
    try {
      final repo = ref.read(productRepositoryProvider);
      final res = await repo.updateProduct(product.id, {
        'stockQuantity': newStock,
      });
      if (res.isFailure && mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Failed to update stock: ${res.error}',
          type: SnackbarType.error,
        );
      }
    } catch (e) {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Error: $e',
          type: SnackbarType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final inventoryAsync = ref.watch(shopInventoryProvider);
    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight + 12;
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 24;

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
                      context.go(RoutePaths.sellerDashboard);
                    }
                  },
                ),
                title: Text(
                  'Inventory Management',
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
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            children: [
              // ─── Controls ───
              Padding(
                padding: EdgeInsets.only(
                  top: topPadding,
                  left: AppSpacing.lg,
                  right: AppSpacing.lg,
                  bottom: 12,
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (val) =>
                          setState(() => _searchQuery = val.toLowerCase()),
                      style: TextStyle(
                        color: context.colors.textPrimary,
                        fontSize: 14,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search SKU or product name...',
                        hintStyle: TextStyle(
                          color: context.colors.textTertiary,
                          fontSize: 14,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: context.colors.textSecondary,
                          size: 20,
                        ),
                        filled: true,
                        fillColor: context.colors.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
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
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: [
                          _buildFilterChip('All items', 'all'),
                          const SizedBox(width: 8),
                          _buildFilterChip('Low stock (<5)', 'low_stock'),
                          const SizedBox(width: 8),
                          _buildFilterChip('Out of stock', 'out_of_stock'),
                          const SizedBox(width: 8),
                          _buildFilterChip('Active', 'active'),
                          const SizedBox(width: 8),
                          _buildFilterChip('Inactive', 'inactive'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ─── List ───
              Expanded(
                child: inventoryAsync.when(
                  loading: () => const Center(
                    child: CupertinoActivityIndicator(radius: 14),
                  ),
                  error: (err, stack) => Center(
                    child: Text(
                      'Error loading inventory: $err',
                      style: const TextStyle(color: AppColors.destructive),
                    ),
                  ),
                  data: (products) {
                    var filtered = products.where((p) {
                      if (_searchQuery.isNotEmpty &&
                          !p.name.toLowerCase().contains(_searchQuery)) {
                        return false;
                      }

                      if (_filter == 'low_stock') {
                        return p.stockQuantity > 0 && p.stockQuantity < 5;
                      }
                      if (_filter == 'out_of_stock') {
                        return p.stockQuantity == 0;
                      }
                      if (_filter == 'active') {
                        return p.status.name == 'active';
                      }
                      if (_filter == 'inactive') {
                        return p.status.name != 'active';
                      }

                      return true;
                    }).toList();

                    if (filtered.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                color: context.colors.surfaceVariant,
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: Icon(
                                Icons.inventory_2_rounded,
                                size: 36,
                                color: context.colors.textTertiary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No products found matching filters.',
                              style: TextStyle(
                                color: context.colors.textSecondary,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (_filter != 'all' || _searchQuery.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              TextButton(
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  _searchController.clear();
                                  setState(() {
                                    _searchQuery = '';
                                    _filter = 'all';
                                  });
                                },
                                child: const Text(
                                  'Clear Filters',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }

                    return ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: EdgeInsets.only(
                        left: AppSpacing.lg,
                        right: AppSpacing.lg,
                        bottom: bottomPadding,
                        top: 4,
                      ),
                      itemCount: filtered.length,
                      separatorBuilder: (ctx, i) => const SizedBox(height: 12),
                      itemBuilder: (ctx, i) {
                        final product = filtered[i];
                        final isLowStock = product.stockQuantity > 0 &&
                            product.stockQuantity < 5;
                        final isOutOfStock = product.stockQuantity == 0;
                        final hasImage = product.primaryImageUrl != null &&
                            product.primaryImageUrl!.isNotEmpty;

                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: context.colors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: context.colors.border
                                  .withValues(alpha: 0.6),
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
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              context.push(
                                RoutePaths.sellerEditProduct.replaceAll(
                                  ':id',
                                  product.id,
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(14),
                            child: Row(
                              children: [
                                // Product Image
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    width: 68,
                                    height: 68,
                                    color: context.colors.surfaceVariant,
                                    child: hasImage
                                        ? AppImage(
                                            product.primaryImageUrl!,
                                            fit: BoxFit.cover,
                                          )
                                        : Icon(
                                            Icons.image_not_supported_rounded,
                                            color: context.colors.textTertiary,
                                            size: 24,
                                          ),
                                  ),
                                ),
                                const SizedBox(width: 14),

                                // Details
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        product.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          letterSpacing: -0.2,
                                          color: context.colors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '৳${product.finalPrice.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isOutOfStock
                                                  ? AppColors.destructive
                                                      .withValues(alpha: 0.12)
                                                  : (isLowStock
                                                      ? AppColors.warning
                                                          .withValues(
                                                              alpha: 0.12)
                                                      : AppColors.success
                                                          .withValues(
                                                              alpha: 0.12)),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              isOutOfStock
                                                  ? 'OUT OF STOCK'
                                                  : (isLowStock
                                                      ? 'LOW STOCK'
                                                      : 'IN STOCK'),
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 0.3,
                                                color: isOutOfStock
                                                    ? AppColors.destructive
                                                    : (isLowStock
                                                        ? AppColors.warning
                                                        : AppColors.success),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          if (product.status.name != 'active')
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: context
                                                    .colors.textTertiary
                                                    .withValues(alpha: 0.15),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                product.status.displayName
                                                    .toUpperCase(),
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
                                                  color: context
                                                      .colors.textSecondary,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                // iOS Stepper Style Quick Stock Adjust
                                Container(
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: context.colors.border
                                          .withValues(alpha: 0.6),
                                      width: 0.5,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                    color: context.colors.surfaceVariant,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(
                                          Icons.remove_rounded,
                                          size: 16,
                                        ),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 32,
                                          minHeight: 32,
                                        ),
                                        onPressed: product.stockQuantity > 0
                                            ? () => _updateStock(
                                                  product,
                                                  product.stockQuantity - 1,
                                                )
                                            : null,
                                      ),
                                      Container(
                                        width: 34,
                                        alignment: Alignment.center,
                                        child: Text(
                                          '${product.stockQuantity}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color: isOutOfStock
                                                ? AppColors.destructive
                                                : context.colors.textPrimary,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.add_rounded,
                                          size: 16,
                                        ),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 32,
                                          minHeight: 32,
                                        ),
                                        onPressed: () => _updateStock(
                                          product,
                                          product.stockQuantity + 1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _filter == value;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _filter = value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary
              : context.colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : context.colors.border.withValues(alpha: 0.6),
            width: 0.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : context.colors.textSecondary,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
