import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../data/models/product_model.dart';
import '../providers/search_providers.dart';
import '../providers/home_providers.dart';
import '../../../core/widgets/app_image.dart';
import 'package:chawa/app/theme/chawa_colors.dart';
import '../../../data/repositories/search_repository.dart';
import 'ai_search_screen.dart';
import '../widgets/voice_search_modal.dart';


import '../../../core/widgets/chawa_ambient_background.dart';
import '../../../core/widgets/chawa_glass_card.dart';
import '../../../core/widgets/chawa_product_skeleton.dart';

/// C7: Search Landing Screen (Apple HIG Polished)
/// Interactive search hub with live instant filtering, category chips, recent history, and full product catalog!
class SearchLandingScreen extends ConsumerStatefulWidget {
  const SearchLandingScreen({super.key});

  @override
  ConsumerState<SearchLandingScreen> createState() =>
      _SearchLandingScreenState();
}

class _SearchLandingScreenState extends ConsumerState<SearchLandingScreen> {
  final _searchController = TextEditingController();
  String _liveQuery = '';
  List<String> _suggestions = [];
  int _selectedSegment = 0; // 0: Catalog Search, 1: AI Assistant
  String? _forwardedAiQuery;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      final query = _searchController.text.trim().toLowerCase();
      if (_liveQuery != query) {
        setState(() {
          _liveQuery = query;
        });
        if (query.length >= 2) {
          ref.read(searchRepositoryProvider).getSuggestions(query).then((suggs) {
            if (mounted) setState(() => _suggestions = suggs);
          });
        } else {
          if (_suggestions.isNotEmpty) setState(() => _suggestions = []);
        }
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch(String query) {
    if (query.trim().isEmpty) return;
    ref.read(searchQueryProvider.notifier).updateQuery(query.trim());
    ref.read(recentSearchesProvider.notifier).addSearch(query.trim());
    context.push(RoutePaths.customerSearchResults);
  }

  void _switchToAiWithQuery(String query) {
    HapticFeedback.mediumImpact();
    setState(() {
      _forwardedAiQuery = query;
      _selectedSegment = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final recentSearches = ref.watch(recentSearchesProvider);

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
              context.go(RoutePaths.customerHome);
            }
          },
        ),
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: AppSpacing.md),
          child: SizedBox(
            height: 42,
            child: TextField(
              controller: _searchController,
              autofocus: false,
              textInputAction: TextInputAction.search,
              onSubmitted: _submitSearch,
              style: TextStyle(
                fontSize: 14,
                color: context.colors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: _selectedSegment == 0
                    ? 'Search verified shops & products...'
                    : 'Chat with Chawa AI...',
                hintStyle: TextStyle(
                  fontSize: 14,
                  color: context.colors.textTertiary,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                filled: true,
                fillColor: context.colors.inputFill,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: context.colors.border.withValues(alpha: 0.5),
                    width: 0.5,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: context.colors.border.withValues(alpha: 0.5),
                    width: 0.5,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1,
                  ),
                ),
                prefixIcon: Icon(
                  _selectedSegment == 0
                      ? Icons.search_rounded
                      : Icons.auto_awesome_rounded,
                  color: _selectedSegment == 0
                      ? context.colors.textTertiary
                      : AppColors.primary,
                  size: 20,
                ),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      key: const Key('voice_search_button'),
                      tooltip: 'Voice Search (Bangla & English)',
                      icon: const Icon(
                        Icons.mic_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      onPressed: () {
                        VoiceSearchModal.show(
                          context,
                          onResult: (voiceQuery) {
                            _searchController.text = voiceQuery;
                            _submitSearch(voiceQuery);
                          },
                        );
                      },
                    ),
                    if (_liveQuery.isNotEmpty && _selectedSegment == 0)
                      GestureDetector(
                        onTap: () => _switchToAiWithQuery(_liveQuery),
                        child: Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 12,
                                color: AppColors.primary,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Ask AI',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (_liveQuery.isNotEmpty)
                      IconButton(
                        icon: Icon(
                          Icons.cancel_rounded,
                          color: context.colors.textTertiary,
                          size: 18,
                        ),
                        onPressed: () {
                          _searchController.clear();
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(46),
          child: Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: SizedBox(
                  width: double.infinity,
                  child: CupertinoSlidingSegmentedControl<int>(
                groupValue: _selectedSegment,
                backgroundColor:
                    context.colors.surfaceVariant.withValues(alpha: 0.5),
                thumbColor: context.colors.surface,
                children: {
                  0: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_rounded,
                          size: 15,
                          color: _selectedSegment == 0
                              ? AppColors.primary
                              : context.colors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Catalog Search',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: _selectedSegment == 0
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: _selectedSegment == 0
                                ? context.colors.textPrimary
                                : context.colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  1: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Chawa AI Assistant',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: _selectedSegment == 1
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: _selectedSegment == 1
                                ? AppColors.primary
                                : context.colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                },
                onValueChanged: (val) {
                  if (val != null) {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedSegment = val);
                  }
                },
              ),
            ),
          ),
        ),
      ),
    ),
      ),
      body: ChawaAmbientBackground(
        type: ChawaAmbientType.indigo,
        child: _selectedSegment == 1
            ? AiSearchScreen(
                embedded: true,
                initialQuery: _forwardedAiQuery,
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                if (_suggestions.isNotEmpty) ...[
                  SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: _suggestions.map((sugg) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0, bottom: 12.0),
                    child: ActionChip(
                      avatar: const Icon(Icons.search_rounded, size: 14),
                      label: Text(sugg, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      backgroundColor: context.colors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: context.colors.border, width: 0.5),
                      ),
                      onPressed: () {
                        _searchController.text = sugg;
                        _submitSearch(sugg);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
          if (_liveQuery.isEmpty) ...[
            Text(
              'Popular Categories',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildChip('Fashion'),
                _buildChip('Electronics'),
                _buildChip('Beauty'),
                _buildChip('Groceries'),
                _buildChip('Gadgets'),
                _buildChip('Footwear'),
                _buildChip('Traditional Wear'),
                _buildBilingualChip('🔥 আজকের ডিল • Deals', 'Discount'),
                _buildBilingualChip('👗 শাড়ি ও পাঞ্জাবি • Traditional', 'Traditional Wear'),
                _buildBilingualChip('🎧 গ্যাজেট • Gadgets', 'Gadgets'),
                _buildBilingualChip('🛒 গ্রোসারি • Groceries', 'Groceries'),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Searches',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                ),
                if (recentSearches.isNotEmpty)
                  TextButton(
                    onPressed: () => ref
                        .read(recentSearchesProvider.notifier)
                        .clearSearches(),
                    child: Text(
                      'Clear All',
                      style: TextStyle(
                        color: context.colors.textTertiary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            if (recentSearches.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Text(
                  'No recent searches yet.',
                  style: TextStyle(color: context.colors.textTertiary, fontSize: 13),
                ),
              )
            else
              ...recentSearches
                  .take(4)
                  .map(
                    (term) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.history_rounded,
                        color: context.colors.textTertiary,
                      ),
                      title: Text(term, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                      trailing: Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: context.colors.textTertiary,
                      ),
                      onTap: () {
                        _searchController.text = term;
                        _submitSearch(term);
                      },
                    ),
                  ),
            const Divider(height: 32),
          ],

          if (_liveQuery.isNotEmpty) ...[
            ref.watch(homeShopsProvider).when(
                  data: (shops) {
                    final tokens = SearchRepository.expandBilingualTokens(_liveQuery);
                    final matchedShops = shops.where((s) {
                      final nameL = s.name.toLowerCase();
                      final descL = s.description.toLowerCase();
                      if (nameL.contains(_liveQuery) || descL.contains(_liveQuery)) {
                        return true;
                      }
                      return tokens.any((t) => t.length >= 2 && (nameL.contains(t) || descL.contains(t)));
                    }).take(4).toList();
                    if (matchedShops.isEmpty) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Matching Verified Shops',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: matchedShops.map((shop) {
                            return ActionChip(
                              avatar: const Icon(
                                Icons.storefront_rounded,
                                size: 15,
                                color: AppColors.primary,
                              ),
                              label: Text(shop.name),
                              onPressed: () => context.push(
                                RoutePaths.shopProfile(shop.id),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                      ],
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
          ],
          // All Products / Live Filtered Catalog
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _liveQuery.isNotEmpty
                    ? 'Matching Products'
                    : 'Explore All Products',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
              ),
              if (_liveQuery.isNotEmpty)
                TextButton(
                  onPressed: () => _submitSearch(_searchController.text),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'See Full Results',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.primary),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ref
              .watch(homeProductsProvider)
              .when(
                data: (products) {
                  final filtered = _liveQuery.isNotEmpty
                      ? products.where((p) {
                          if (SearchRepository.scoreProduct(p, _liveQuery) > 0) {
                            return true;
                          }
                          if (p.nameLower.contains(_liveQuery)) {
                            return true;
                          }
                          if (p.description.toLowerCase().contains(_liveQuery)) {
                            return true;
                          }
                          if (p.searchTokens.any(
                            (t) => t.toLowerCase().contains(_liveQuery),
                          )) {
                            return true;
                          }
                          return false;
                        }).toList()
                      : products;

                  if (filtered.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 48.0),
                        child: Column(
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: context.colors.inputFill,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Icon(
                                Icons.search_off_rounded,
                                size: 32,
                                color: context.colors.textTertiary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No products found matching "$_liveQuery"',
                              style: TextStyle(
                                color: context.colors.textSecondary,
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          childAspectRatio: 0.62,
                        ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) =>
                        _buildProductCard(context, filtered[index]),
                  );
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: SizedBox(width: 220, height: 280, child: ChawaProductSkeletonCard()),
                  ),
                ),
                error: (err, _) => Center(
                  child: Text(
                    'Error loading products: $err',
                    style: const TextStyle(color: AppColors.destructive),
                  ),
                ),
              ),
          const SizedBox(height: 32),
        ],
      ),
    ),
  ),
),
);
  }

  Widget _buildBilingualChip(String displayLabel, String queryValue) {
    return ActionChip(
      avatar: const Icon(Icons.bolt_rounded, size: 15, color: AppColors.primary),
      label: Text(displayLabel),
      backgroundColor: AppColors.primary.withValues(alpha: 0.08),
      labelStyle: TextStyle(
        color: context.colors.textPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 12.5,
      ),
      side: BorderSide(color: AppColors.primary.withValues(alpha: 0.35), width: 0.8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onPressed: () {
        _searchController.text = queryValue;
        _submitSearch(queryValue);
      },
    );
  }

  Widget _buildChip(String label) {
    return ActionChip(
      label: Text(label),
      backgroundColor: context.colors.surface,
      labelStyle: TextStyle(
        color: context.colors.textPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
      side: BorderSide(color: context.colors.border.withValues(alpha: 0.6), width: 0.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onPressed: () {
        _searchController.text = label;
        _submitSearch(label);
      },
    );
  }

  Widget _buildProductCard(BuildContext context, ProductModel product) {
    final hasDiscount =
        (product.discountValue ?? 0) > 0 && product.finalPrice < product.price;

    return ChawaGlassCard(
      borderRadius: 18,
      padding: EdgeInsets.zero,
      onTap: () => context.push(RoutePaths.productDetails(product.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
            // Image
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
            // Details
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
      );
  }
}

