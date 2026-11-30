import '../../../core/widgets/chawa_product_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../data/models/product_model.dart';
import '../providers/search_providers.dart';
import '../../../core/widgets/app_image.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// C8: Search Results Screen (Apple HIG Polished)
class SearchResultsScreen extends ConsumerWidget {
  const SearchResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(searchQueryProvider);
    final searchState = ref.watch(searchResultsProvider);

    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () {
            HapticFeedback.lightImpact();
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RoutePaths.customerSearch);
            }
          },
        ),
        title: Text(
          query.isNotEmpty ? 'Results: "$query"' : 'Search Results',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showFilterModal(context, ref),
                    icon: const Icon(Icons.tune_rounded, size: 16),
                    label: Text(
                      ref.watch(searchMinPriceProvider) != null ||
                              ref.watch(searchMaxPriceProvider) != null
                          ? 'Filters (Active)'
                          : 'Filters',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: ref.watch(searchMinPriceProvider) != null ||
                              ref.watch(searchMaxPriceProvider) != null
                          ? AppColors.primary
                          : context.colors.surface,
                      foregroundColor: ref.watch(searchMinPriceProvider) != null ||
                              ref.watch(searchMaxPriceProvider) != null
                          ? Colors.white
                          : context.colors.textPrimary,
                      side: BorderSide(
                        color: ref.watch(searchMinPriceProvider) != null ||
                                ref.watch(searchMaxPriceProvider) != null
                            ? AppColors.primary
                            : context.colors.border.withValues(alpha: 0.6),
                        width: 0.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showSortModal(context, ref),
                    icon: const Icon(Icons.sort_rounded, size: 16),
                    label: Text(
                      ref.watch(searchSortProvider) != ProductSortOption.relevance
                          ? ref.watch(searchSortProvider).label
                          : 'Sort',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: ref.watch(searchSortProvider) !=
                              ProductSortOption.relevance
                          ? AppColors.primary
                          : context.colors.surface,
                      foregroundColor: ref.watch(searchSortProvider) !=
                              ProductSortOption.relevance
                          ? Colors.white
                          : context.colors.textPrimary,
                      side: BorderSide(
                        color: ref.watch(searchSortProvider) !=
                                ProductSortOption.relevance
                            ? AppColors.primary
                            : context.colors.border.withValues(alpha: 0.6),
                        width: 0.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: searchState.when(
        data: (products) {
          if (products.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(
                      Icons.search_off_rounded,
                      size: 36,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No products found',
                    style: TextStyle(
                      color: context.colors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Try adjusting your keywords or price filters',
                    style: TextStyle(color: context.colors.textSecondary, fontSize: 13),
                  ),
                ],
              ),
            );
          }

          return GridView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.lg),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.62,
            ),
            itemCount: products.length,
            itemBuilder: (context, index) =>
                _SearchResultCard(product: products[index]),
          );
        },
        loading: () => const Center(
          child: SizedBox(width: 220, height: 280, child: ChawaProductSkeletonCard()),
        ),
        error: (err, stack) => Center(
          child: Text(
            'Error: $err',
            style: const TextStyle(color: AppColors.destructive),
          ),
        ),
      ),
    );
  }

  void _showSortModal(BuildContext context, WidgetRef ref) {
    final currentSort = ref.read(searchSortProvider);
    showModalBottomSheet(
      context: context,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Apple Handle Bar
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: context.colors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                const Icon(Icons.sort_rounded, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Sort Products',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...ProductSortOption.values.map((option) {
              final isSelected = currentSort == option;
              return ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                title: Text(
                  option.label,
                  style: TextStyle(
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? AppColors.primary : context.colors.textPrimary,
                  ),
                ),
                trailing: isSelected
                    ? const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 20)
                    : null,
                onTap: () {
                  ref.read(searchSortProvider.notifier).state = option;
                  Navigator.pop(ctx);
                },
              );
            }),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _showFilterModal(BuildContext context, WidgetRef ref) {
    final minPrice = ref.read(searchMinPriceProvider);
    final maxPrice = ref.read(searchMaxPriceProvider);

    showModalBottomSheet(
      context: context,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Apple Handle Bar
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: context.colors.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.tune_rounded, color: AppColors.primary, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Filter by Price',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: () {
                        ref.read(searchMinPriceProvider.notifier).state = null;
                        ref.read(searchMaxPriceProvider.notifier).state = null;
                        Navigator.pop(ctx);
                      },
                      child: const Text('Reset', style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildPriceChip(
                      context: context,
                      label: 'All Prices',
                      isSelected: minPrice == null && maxPrice == null,
                      onTap: () {
                        ref.read(searchMinPriceProvider.notifier).state = null;
                        ref.read(searchMaxPriceProvider.notifier).state = null;
                        Navigator.pop(ctx);
                      },
                    ),
                    _buildPriceChip(
                      context: context,
                      label: 'Under ৳500',
                      isSelected: minPrice == null && maxPrice == 500,
                      onTap: () {
                        ref.read(searchMinPriceProvider.notifier).state = null;
                        ref.read(searchMaxPriceProvider.notifier).state = 500;
                        Navigator.pop(ctx);
                      },
                    ),
                    _buildPriceChip(
                      context: context,
                      label: '৳500 - ৳1,500',
                      isSelected: minPrice == 500 && maxPrice == 1500,
                      onTap: () {
                        ref.read(searchMinPriceProvider.notifier).state = 500;
                        ref.read(searchMaxPriceProvider.notifier).state = 1500;
                        Navigator.pop(ctx);
                      },
                    ),
                    _buildPriceChip(
                      context: context,
                      label: '৳1,500 - ৳3,000',
                      isSelected: minPrice == 1500 && maxPrice == 3000,
                      onTap: () {
                        ref.read(searchMinPriceProvider.notifier).state = 1500;
                        ref.read(searchMaxPriceProvider.notifier).state = 3000;
                        Navigator.pop(ctx);
                      },
                    ),
                    _buildPriceChip(
                      context: context,
                      label: 'Over ৳3,000',
                      isSelected: minPrice == 3000 && maxPrice == null,
                      onTap: () {
                        ref.read(searchMinPriceProvider.notifier).state = 3000;
                        ref.read(searchMaxPriceProvider.notifier).state = null;
                        Navigator.pop(ctx);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPriceChip({
    required BuildContext context,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return ActionChip(
      label: Text(label),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : context.colors.textPrimary,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        fontSize: 13,
      ),
      backgroundColor: isSelected ? AppColors.primary : context.colors.surface,
      side: BorderSide(
        color: isSelected ? AppColors.primary : context.colors.border.withValues(alpha: 0.6),
        width: 0.5,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onPressed: onTap,
    );
  }
}

class _SearchResultCard extends StatelessWidget {
  final ProductModel product;
  const _SearchResultCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final hasDiscount =
        (product.discountValue ?? 0) > 0 && product.finalPrice < product.price;

    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: context.colors.border.withValues(alpha: 0.5),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(RoutePaths.productDetails(product.id)),
        borderRadius: BorderRadius.circular(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Stack(
                children: [
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: context.colors.surfaceVariant,
                      image: product.primaryImageUrl != null &&
                              product.primaryImageUrl!.isNotEmpty
                          ? DecorationImage(
                              image: appImageProvider(
                                product.primaryImageUrl!,
                              ),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: (product.primaryImageUrl == null ||
                            product.primaryImageUrl!.isEmpty)
                        ? Center(
                            child: Icon(
                              Icons.shopping_bag_rounded,
                              color: context.colors.textTertiary,
                              size: 36,
                            ),
                          )
                        : null,
                  ),
                  if (hasDiscount)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.destructive,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          product.discountType == 'percentage'
                              ? '-${(product.discountValue ?? 0).toInt()}%'
                              : '-৳${(product.discountValue ?? 0).toInt()}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: context.colors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: AppColors.ratingFilled,
                          size: 14,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          product.ratingAverage.toStringAsFixed(1),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        Text(
                          ' (${product.ratingCount})',
                          style: TextStyle(
                            fontSize: 10,
                            color: context.colors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '৳${product.finalPrice.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        if (hasDiscount) ...[
                          const SizedBox(width: 6),
                          Text(
                            '৳${product.price.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 11,
                              color: context.colors.textTertiary,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

