import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/chawa_colors.dart';
import '../../../core/utils/category_icon_helper.dart';
import '../../../core/utils/result.dart';
import '../../../core/utils/search_token_utils.dart';
import '../../../core/widgets/chawa_snackbar.dart';
import '../../../data/models/category_model.dart';
import '../../../data/repositories/category_repository.dart';

final adminCategoriesProvider =
    StreamProvider.autoDispose<List<CategoryModel>>((ref) {
      return ref.watch(categoryRepositoryProvider).streamAllCategories();
    });

/// A11: Admin Product Category Management Screen
/// Provides full category and icon management:
/// - Add, edit, deactivate, and remove categories
/// - Curated Apple HIG icon picker or custom web image URL
/// - Clear/reset category icons to intelligent name/slug auto-detect
/// - Re-ordering, bilingual names (EN & BN), and active status toggle
class AdminCategoriesScreen extends ConsumerStatefulWidget {
  const AdminCategoriesScreen({super.key});

  @override
  ConsumerState<AdminCategoriesScreen> createState() =>
      _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState extends ConsumerState<AdminCategoriesScreen> {
  String _searchQuery = '';
  String _filterMode = 'all'; // 'all', 'active', 'inactive'
  bool _isDeploying = false;

  Future<void> _deployCategories() async {
    HapticFeedback.selectionClick();
    final confirm = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Deploy Curated Categories'),
        content: const Padding(
          padding: EdgeInsets.only(top: 8.0),
          child: Text(
            'This will deploy or update the complete set of 18 curated Apple HIG categories with Bengali and English translations and icon presets directly into Cloud Firestore.\n\nExisting categories will be preserved or merged.',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Deploy 18 Categories'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    HapticFeedback.mediumImpact();
    setState(() => _isDeploying = true);
    final res = await ref.read(categoryRepositoryProvider).deployDefaultCategories();
    if (!mounted) return;
    setState(() => _isDeploying = false);

    if (res.isSuccess) {
      ChawaSnackbar.showSuccess(
        context,
        'Successfully deployed ${res.value} categories to Firestore!',
      );
    } else {
      ChawaSnackbar.showError(
        context,
        res.error ?? 'Failed to deploy categories',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesState = ref.watch(adminCategoriesProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              color: context.colors.surface.withValues(alpha: 0.85),
            ),
          ),
        ),
        title: Text(
          'Product Categories',
          style: TextStyle(
            color: context.colors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 17,
            letterSpacing: -0.4,
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: context.colors.textPrimary,
            size: 20,
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RoutePaths.adminDashboard);
            }
          },
        ),
        actions: [
          IconButton(
            icon: _isDeploying
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CupertinoActivityIndicator(radius: 9),
                  )
                : const Icon(
                    Icons.cloud_sync_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
            tooltip: 'Deploy Curated Categories (18)',
            onPressed: _isDeploying ? null : _deployCategories,
          ),
          IconButton(
            icon: const Icon(
              Icons.add_circle_outline_rounded,
              color: AppColors.primary,
              size: 24,
            ),
            tooltip: 'Add Category',
            onPressed: () {
              HapticFeedback.lightImpact();
              _showCategoryModal(context, null);
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: categoriesState.when(
              data: (categories) {
                final filtered = categories.where((cat) {
                  // Status filter
                  if (_filterMode == 'active' && !cat.isActive) return false;
                  if (_filterMode == 'inactive' && cat.isActive) return false;

                  // Search query filter
                  if (_searchQuery.trim().isNotEmpty) {
                    final q = _searchQuery.toLowerCase().trim();
                    final matchesEn = cat.nameEn.toLowerCase().contains(q);
                    final matchesBn = cat.nameBn.toLowerCase().contains(q);
                    final matchesSlug = cat.slug.toLowerCase().contains(q);
                    if (!matchesEn && !matchesBn && !matchesSlug) return false;
                  }
                  return true;
                }).toList();

                return Column(
                  children: [
                    // Search & Filter header
                    _buildSearchAndFilters(categories),

                    // Categories List
                    Expanded(
                      child: filtered.isEmpty
                          ? _buildEmptyState()
                          : ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.md,
                              ),
                              itemCount: filtered.length,
                              separatorBuilder: (ctx, i) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (ctx, i) {
                                final cat = filtered[i];
                                return _buildCategoryCard(cat);
                              },
                            ),
                    ),
                  ],
                );
              },
              loading: () => const Center(
                child: CupertinoActivityIndicator(radius: 14),
              ),
              error: (e, st) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Text(
                    'Error loading categories: $e',
                    style: const TextStyle(color: AppColors.destructive),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          HapticFeedback.selectionClick();
          _showCategoryModal(context, null);
        },
        backgroundColor: AppColors.primary,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: const Icon(Icons.add_rounded, color: Colors.white, size: 20),
        label: const Text(
          'Add Category',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
            letterSpacing: -0.2,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchAndFilters(List<CategoryModel> allCategories) {
    final activeCount = allCategories.where((c) => c.isActive).length;
    final inactiveCount = allCategories.length - activeCount;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(
          bottom: BorderSide(
            color: context.colors.border.withValues(alpha: 0.5),
            width: 0.5,
          ),
        ),
      ),
      child: Column(
        children: [
          // Cupertino-inspired Search Bar
          TextField(
            onChanged: (val) => setState(() => _searchQuery = val),
            style: TextStyle(
              fontSize: 14,
              color: context.colors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Search categories or icons...',
              hintStyle: TextStyle(
                color: context.colors.textTertiary,
                fontSize: 14,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 20,
                color: context.colors.textTertiary,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: context.colors.textSecondary,
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              isDense: true,
              filled: true,
              fillColor: context.colors.surfaceVariant.withValues(alpha: 0.65),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: context.colors.border.withValues(alpha: 0.4),
                  width: 0.5,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: context.colors.border.withValues(alpha: 0.4),
                  width: 0.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.0,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Cupertino Segmented Control Filter
          SizedBox(
            width: double.infinity,
            child: CupertinoSlidingSegmentedControl<String>(
              groupValue: _filterMode,
              thumbColor: context.colors.surface,
              backgroundColor:
                  context.colors.surfaceVariant.withValues(alpha: 0.5),
              children: {
                'all': Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text(
                    'All (${allCategories.length})',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: _filterMode == 'all'
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: _filterMode == 'all'
                          ? context.colors.textPrimary
                          : context.colors.textSecondary,
                    ),
                  ),
                ),
                'active': Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text(
                    'Active ($activeCount)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: _filterMode == 'active'
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: _filterMode == 'active'
                          ? const Color(0xFF34C759)
                          : context.colors.textSecondary,
                    ),
                  ),
                ),
                'inactive': Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text(
                    'Inactive ($inactiveCount)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: _filterMode == 'inactive'
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: _filterMode == 'inactive'
                          ? Colors.amber.shade800
                          : context.colors.textSecondary,
                    ),
                  ),
                ),
              },
              onValueChanged: (val) {
                if (val != null) {
                  HapticFeedback.selectionClick();
                  setState(() => _filterMode = val);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: context.colors.surfaceVariant.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: context.colors.border.withValues(alpha: 0.5),
                  width: 0.5,
                ),
              ),
              child: Icon(
                Icons.category_rounded,
                size: 32,
                color: context.colors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isNotEmpty
                  ? 'No matching categories found'
                  : 'No categories available yet',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: context.colors.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Try modifying your search or filter selection'
                  : 'Tap below to add your first store category with a custom icon',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: context.colors.textSecondary,
              ),
            ),
            if (_searchQuery.isEmpty) ...[
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      _showCategoryModal(context, null);
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Category'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isDeploying ? null : _deployCategories,
                    icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                    label: const Text('Deploy 18 Curated Categories'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: BorderSide(
                        color: AppColors.primary.withValues(alpha: 0.6),
                        width: 0.8,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryCard(CategoryModel cat) {
    final isActive = cat.isActive;
    final preset = CategoryIconHelper.resolveCategoryIcon(cat);
    final isCustomImage = CategoryIconHelper.isWebUrl(cat.iconUrl);

    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.colors.border.withValues(alpha: 0.5),
          width: 0.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Category Icon Preview with Squircle border
            CategoryIconHelper.buildIconWidget(
              context: context,
              category: cat,
              containerSize: 48,
              size: 24,
              borderRadius: BorderRadius.circular(14),
            ),
            const SizedBox(width: 14),

            // Category Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          cat.nameEn,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            letterSpacing: -0.2,
                            color: isActive
                                ? context.colors.textPrimary
                                : context.colors.textSecondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Order Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.surfaceVariant,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '#${cat.displayOrder}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: context.colors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),

                      // Active / Inactive status pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isActive
                              ? const Color(0xFF34C759).withValues(alpha: 0.15)
                              : Colors.amber.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isActive ? 'Active' : 'Inactive',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isActive
                                ? const Color(0xFF34C759)
                                : Colors.amber.shade800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),

                  // Subtitle: Bengali Name and Icon source
                  Row(
                    children: [
                      if (cat.nameBn.isNotEmpty) ...[
                        Text(
                          cat.nameBn,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.colors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '•',
                          style: TextStyle(
                            fontSize: 10,
                            color: context.colors.textTertiary,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          isCustomImage
                              ? 'Image URL'
                              : (cat.iconUrl != null && cat.iconUrl!.isNotEmpty
                                  ? preset.label
                                  : 'Auto: ${preset.label}'),
                          style: TextStyle(
                            fontSize: 11,
                            color: context.colors.textTertiary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Actions
            IconButton(
              icon: const Icon(
                Icons.edit_outlined,
                color: Color(0xFF007AFF),
                size: 20,
              ),
              tooltip: 'Edit Category & Icon',
              onPressed: () {
                HapticFeedback.lightImpact();
                _showCategoryModal(context, cat);
              },
            ),
            IconButton(
              icon: Icon(
                isActive
                    ? Icons.delete_outline_rounded
                    : Icons.settings_backup_restore_rounded,
                color: isActive
                    ? AppColors.destructive
                    : const Color(0xFF34C759),
                size: 20,
              ),
              tooltip: isActive ? 'Delete / Deactivate' : 'Reactivate Category',
              onPressed: () {
                HapticFeedback.lightImpact();
                _deleteOrReactivateCategory(cat);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showCategoryModal(BuildContext context, CategoryModel? existing) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _CategoryEditSheet(
        existing: existing,
        onSaved: () {
          ref.invalidate(adminCategoriesProvider);
        },
      ),
    );
  }

  void _deleteOrReactivateCategory(CategoryModel cat) {
    if (!cat.isActive) {
      // Reactivate confirmation
      showCupertinoDialog(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text('Reactivate Category'),
          content: Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Text(
              'Reactivate "${cat.nameEn}"?\n\nThis category and its products will be visible to shoppers again.',
            ),
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () async {
                Navigator.pop(ctx);
                final repo = ref.read(categoryRepositoryProvider);
                final updated = cat.copyWith(isActive: true);
                final res = await repo.updateCategory(updated);
                if (mounted) {
                  if (res.isFailure) {
                    ChawaSnackbar.show(
                      context,
                      message: res.error!,
                      type: SnackbarType.error,
                    );
                  } else {
                    ChawaSnackbar.show(
                      context,
                      message: 'Category "${cat.nameEn}" reactivated!',
                      type: SnackbarType.success,
                    );
                  }
                }
              },
              child: const Text(
                'Reactivate',
                style: TextStyle(color: Color(0xFF34C759)),
              ),
            ),
          ],
        ),
      );
      return;
    }

    // Delete / Deactivate dialog
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Delete / Deactivate Category'),
        content: Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Text(
            'Delete or deactivate "${cat.nameEn}"?\n\n'
            'If active products currently reference this category, it will be safely deactivated (marked inactive) '
            'to preserve existing order records and product integrity (§22).',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                final catId = cat.id;
                final prodSnap = await FirebaseFirestore.instance
                    .collection('products')
                    .where('categoryId', isEqualTo: catId)
                    .limit(1)
                    .get();

                final repo = ref.read(categoryRepositoryProvider);
                if (prodSnap.docs.isNotEmpty) {
                  // Products exist! Safely deactivate
                  final updated = cat.copyWith(isActive: false);
                  final res = await repo.updateCategory(updated);

                  if (mounted) {
                    if (res.isFailure) {
                      ChawaSnackbar.show(
                        context,
                        message: res.error!,
                        type: SnackbarType.error,
                      );
                    } else {
                      ChawaSnackbar.show(
                        context,
                        message:
                            'Category "${cat.nameEn}" has linked products. Deactivated instead of deleted (§22).',
                        type: SnackbarType.warning,
                      );
                    }
                  }
                } else {
                  // Safe to delete permanently
                  final res = await repo.deleteCategory(cat.id);
                  if (mounted) {
                    if (res.isFailure) {
                      ChawaSnackbar.show(
                        context,
                        message: res.error!,
                        type: SnackbarType.error,
                      );
                    } else {
                      ChawaSnackbar.show(
                        context,
                        message: 'Category deleted: ${cat.nameEn}',
                        type: SnackbarType.success,
                      );
                    }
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
              }
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }
}

/// Comprehensive Category & Icon Management Bottom Sheet
class _CategoryEditSheet extends ConsumerStatefulWidget {
  final CategoryModel? existing;
  final VoidCallback onSaved;

  const _CategoryEditSheet({
    required this.existing,
    required this.onSaved,
  });

  @override
  ConsumerState<_CategoryEditSheet> createState() => _CategoryEditSheetState();
}

class _CategoryEditSheetState extends ConsumerState<_CategoryEditSheet> {
  late final TextEditingController _nameEnController;
  late final TextEditingController _nameBnController;
  late final TextEditingController _slugController;
  late final TextEditingController _orderController;
  late final TextEditingController _imageUrlController;

  bool _isActive = true;
  String? _selectedPresetId;
  bool _useCustomUrl = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _nameEnController = TextEditingController(text: ex?.nameEn ?? '');
    _nameBnController = TextEditingController(text: ex?.nameBn ?? '');
    _slugController = TextEditingController(text: ex?.slug ?? '');
    _orderController =
        TextEditingController(text: (ex?.displayOrder ?? 0).toString());

    _isActive = ex?.isActive ?? true;

    final iconUrl = ex?.iconUrl ?? '';
    if (CategoryIconHelper.isWebUrl(iconUrl)) {
      _useCustomUrl = true;
      _imageUrlController = TextEditingController(text: iconUrl);
      _selectedPresetId = null;
    } else {
      _useCustomUrl = false;
      _imageUrlController = TextEditingController();
      _selectedPresetId = CategoryIconHelper.getPresetById(iconUrl)?.id;
    }

    _nameEnController.addListener(_onNameEnChanged);
    _imageUrlController.addListener(() => setState(() {}));
  }

  void _onNameEnChanged() {
    if (widget.existing == null && _slugController.text.isEmpty) {
      final generated = _nameEnController.text
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
          .replaceAll(RegExp(r'^-+|-+$'), '');
      _slugController.text = generated;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _nameEnController.removeListener(_onNameEnChanged);
    _nameEnController.dispose();
    _nameBnController.dispose();
    _slugController.dispose();
    _orderController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  CategoryModel get _previewCategory {
    final nameEn = _nameEnController.text.trim().isEmpty
        ? (widget.existing?.nameEn ?? 'Category Name')
        : _nameEnController.text.trim();
    final slug = _slugController.text.trim();

    String? resolvedIcon;
    if (_useCustomUrl && _imageUrlController.text.trim().isNotEmpty) {
      resolvedIcon = _imageUrlController.text.trim();
    } else if (!_useCustomUrl && _selectedPresetId != null) {
      resolvedIcon = _selectedPresetId;
    } else {
      resolvedIcon = null;
    }

    return CategoryModel(
      id: widget.existing?.id ?? 'preview',
      nameEn: nameEn,
      nameBn: _nameBnController.text.trim(),
      slug: slug,
      iconUrl: resolvedIcon,
      isActive: _isActive,
      displayOrder: int.tryParse(_orderController.text.trim()) ?? 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    final previewCat = _previewCategory;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 620,
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Drag handle
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 8),
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.colors.border.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Modal Header
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEditing ? 'Edit Category' : 'Add New Category',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: context.colors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        color: context.colors.textSecondary,
                        size: 22,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                thickness: 0.5,
                color: context.colors.border.withValues(alpha: 0.5),
              ),

              // Scrollable Body
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: 16,
                    bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Live Customer Preview Card
                      _buildCustomerPreviewCard(previewCat),
                      const SizedBox(height: 20),

                      // Section 1: Names and Slug
                      _buildSectionLabel('General Information'),
                      const SizedBox(height: 10),

                      TextField(
                        controller: _nameEnController,
                        decoration: InputDecoration(
                          labelText: 'Category Name (English) *',
                          hintText: 'e.g. Electronics, Fashion, Groceries',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          prefixIcon: const Icon(Icons.title_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),

                      TextField(
                        controller: _nameBnController,
                        decoration: InputDecoration(
                          labelText: 'Category Name (Bengali)',
                          hintText: 'e.g. ইলেকট্রনিক্স, পোশাক, মুদি',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          prefixIcon: const Icon(Icons.translate_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextField(
                              controller: _slugController,
                              decoration: InputDecoration(
                                labelText: 'URL Slug',
                                hintText: 'e.g. electronics',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                prefixIcon: const Icon(Icons.link_rounded),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: TextField(
                              controller: _orderController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'Display Order',
                                hintText: '0, 1, 2...',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                prefixIcon: const Icon(
                                    Icons.format_list_numbered_rounded),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Active Switch with CupertinoSwitch
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: context.colors.surfaceVariant
                              .withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: context.colors.border.withValues(alpha: 0.5),
                            width: 0.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Category Active',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                      color: context.colors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _isActive
                                        ? 'Shoppers can browse and view products in this category'
                                        : 'Hidden from shoppers in home and browse screens',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: context.colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            CupertinoSwitch(
                              value: _isActive,
                              activeTrackColor: const Color(0xFF34C759),
                              onChanged: (val) {
                                HapticFeedback.selectionClick();
                                setState(() => _isActive = val);
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Section 2: Category Icon Configuration
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildSectionLabel('Category Icon'),
                          // Remove / Reset Icon button
                          if (_selectedPresetId != null ||
                              _imageUrlController.text.trim().isNotEmpty)
                            CupertinoButton(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _selectedPresetId = null;
                                  _imageUrlController.clear();
                                  _useCustomUrl = false;
                                });
                              },
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.restart_alt_rounded,
                                    size: 16,
                                    color: AppColors.destructive,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Reset to Auto',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.destructive,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Select a curated Apple HIG icon preset or provide a custom web image URL. If cleared, an icon will be intelligently auto-selected based on name.',
                        style: TextStyle(
                          fontSize: 12,
                          color: context.colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Mode Toggle: Presets vs Custom Image URL
                      SizedBox(
                        width: double.infinity,
                        child: CupertinoSlidingSegmentedControl<bool>(
                          groupValue: _useCustomUrl,
                          thumbColor: context.colors.surface,
                          backgroundColor: context.colors.surfaceVariant
                              .withValues(alpha: 0.5),
                          children: {
                            false: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.grid_view_rounded,
                                    size: 16,
                                    color: !_useCustomUrl
                                        ? AppColors.primary
                                        : context.colors.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Curated Presets',
                                    style: TextStyle(
                                      fontWeight: !_useCustomUrl
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      fontSize: 12,
                                      color: !_useCustomUrl
                                          ? context.colors.textPrimary
                                          : context.colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            true: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.link_rounded,
                                    size: 16,
                                    color: _useCustomUrl
                                        ? AppColors.primary
                                        : context.colors.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Custom Image URL',
                                    style: TextStyle(
                                      fontWeight: _useCustomUrl
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                      fontSize: 12,
                                      color: _useCustomUrl
                                          ? context.colors.textPrimary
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
                              setState(() => _useCustomUrl = val);
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Mode content: Curated Presets Grid or URL Input
                      if (!_useCustomUrl)
                        _buildPresetsGrid()
                      else
                        _buildCustomUrlField(),

                      const SizedBox(height: 28),

                      // Save Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _saveCategory,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CupertinoActivityIndicator(
                                    color: Colors.white,
                                    radius: 10,
                                  ),
                                )
                              : Text(
                                  isEditing
                                      ? 'Save Changes'
                                      : 'Create Category',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCustomerPreviewCard(CategoryModel cat) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colors.surfaceVariant.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: context.colors.border.withValues(alpha: 0.5),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          // Live Icon
          CategoryIconHelper.buildIconWidget(
            context: context,
            category: cat,
            containerSize: 56,
            size: 28,
            borderRadius: BorderRadius.circular(16),
          ),
          const SizedBox(width: 14),

          // Label Preview
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Live App Preview',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: _isActive
                            ? const Color(0xFF34C759).withValues(alpha: 0.2)
                            : Colors.amber.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        _isActive ? 'Active' : 'Inactive',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: _isActive
                              ? const Color(0xFF34C759)
                              : Colors.amber.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  cat.nameEn,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textPrimary,
                  ),
                ),
                if (cat.nameBn.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    cat.nameBn,
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: context.colors.textPrimary,
        letterSpacing: -0.2,
      ),
    );
  }

  Widget _buildPresetsGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: CategoryIconHelper.presets.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.15,
      ),
      itemBuilder: (ctx, index) {
        final preset = CategoryIconHelper.presets[index];
        final isSelected = _selectedPresetId == preset.id;

        return InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() {
              _selectedPresetId = preset.id;
              _imageUrlController.clear();
            });
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            decoration: BoxDecoration(
              color: isSelected
                  ? preset.color.withValues(alpha: 0.12)
                  : context.colors.surfaceVariant.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? preset.color : context.colors.border.withValues(alpha: 0.5),
                width: isSelected ? 2 : 0.5,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  preset.icon,
                  color: isSelected ? preset.color : context.colors.textPrimary,
                  size: 24,
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    preset.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected
                          ? preset.color
                          : context.colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCustomUrlField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _imageUrlController,
          decoration: InputDecoration(
            labelText: 'Image / Icon URL (PNG, JPG, WebP, SVG)',
            hintText: 'https://images.unsplash.com/...',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            prefixIcon: const Icon(Icons.image_outlined),
            suffixIcon: _imageUrlController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _imageUrlController.clear());
                    },
                  )
                : null,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Provide a direct image URL accessible over HTTPS for optimal performance.',
          style: TextStyle(
            fontSize: 11,
            color: context.colors.textTertiary,
          ),
        ),
      ],
    );
  }

  Future<void> _saveCategory() async {
    final nameEn = _nameEnController.text.trim();
    if (nameEn.isEmpty) {
      ChawaSnackbar.show(
        context,
        message: 'Category English name cannot be empty',
        type: SnackbarType.error,
      );
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isSaving = true);

    try {
      final nameBn = _nameBnController.text.trim();
      var slug = _slugController.text.trim().toLowerCase();
      if (slug.isEmpty) {
        slug = nameEn
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
            .replaceAll(RegExp(r'^-+|-+$'), '');
      }

      final displayOrder = int.tryParse(_orderController.text.trim()) ?? 0;

      String? iconUrl;
      if (_useCustomUrl && _imageUrlController.text.trim().isNotEmpty) {
        iconUrl = _imageUrlController.text.trim();
      } else if (!_useCustomUrl && _selectedPresetId != null) {
        iconUrl = _selectedPresetId;
      } else {
        // null means auto-detected
        iconUrl = null;
      }

      // Generate searchTokens
      final searchTokens = {
        ...SearchTokenUtils.generateTokens(nameEn),
        if (nameBn.isNotEmpty) ...SearchTokenUtils.generateTokens(nameBn),
        if (slug.isNotEmpty) ...SearchTokenUtils.generateTokens(slug),
      }.toList();

      final repo = ref.read(categoryRepositoryProvider);
      Result<void> res;

      if (widget.existing != null) {
        final updated = widget.existing!.copyWith(
          nameEn: nameEn,
          nameBn: nameBn,
          slug: slug,
          iconUrl: iconUrl,
          isActive: _isActive,
          displayOrder: displayOrder,
          searchTokens: searchTokens,
        );
        res = await repo.updateCategory(updated);
      } else {
        final newCat = CategoryModel(
          id: '',
          nameEn: nameEn,
          nameBn: nameBn,
          slug: slug,
          iconUrl: iconUrl,
          isActive: _isActive,
          displayOrder: displayOrder,
          searchTokens: searchTokens,
        );
        res = await repo.createCategory(newCat);
      }

      if (mounted) {
        setState(() => _isSaving = false);
        if (res.isFailure) {
          ChawaSnackbar.show(
            context,
            message: res.error!,
            type: SnackbarType.error,
          );
        } else {
          ChawaSnackbar.show(
            context,
            message: widget.existing != null
                ? 'Category updated successfully!'
                : 'Category created successfully!',
            type: SnackbarType.success,
          );
          widget.onSaved();
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ChawaSnackbar.show(
          context,
          message: 'Failed to save category: $e',
          type: SnackbarType.error,
        );
      }
    }
  }
}
