import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/chawa_colors.dart';
import '../../../core/services/supabase_storage_service.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/chawa_snackbar.dart';
import '../../../data/models/enums/shop_status.dart';
import '../../../data/models/product_model.dart';

/// A7: Admin Product Moderation & Oversight Screen
class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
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
        title: Text(
          'Product Moderation',
          style: TextStyle(
            color: context.colors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 17,
            letterSpacing: -0.4,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              children: [
                // Apple HIG Search Field
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: TextField(
                    onChanged: (val) =>
                        setState(() => _searchQuery = val.trim().toLowerCase()),
                    style: TextStyle(
                      fontSize: 14,
                      color: context.colors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search products by name or shop ID...',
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
                      fillColor: context.colors.surfaceVariant
                          .withValues(alpha: 0.65),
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
                ),

                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('products')
                        .limit(50)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(
                          child: CupertinoActivityIndicator(radius: 14),
                        );
                      }

                      var docs = snapshot.data?.docs ?? [];
                      if (_searchQuery.isNotEmpty) {
                        docs = docs.where((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final name =
                              (data['name'] ?? '').toString().toLowerCase();
                          final shopId =
                              (data['shopId'] ?? '').toString().toLowerCase();
                          return name.contains(_searchQuery) ||
                              shopId.contains(_searchQuery);
                        }).toList();
                      }

                      if (docs.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: context.colors.surfaceVariant
                                      .withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  Icons.inventory_2_outlined,
                                  size: 28,
                                  color: context.colors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No products found matching filter.',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: context.colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        itemCount: docs.length,
                        separatorBuilder: (ctx, i) =>
                            const SizedBox(height: 10),
                        itemBuilder: (ctx, i) {
                          final data = docs[i].data() as Map<String, dynamic>;
                          final product = ProductModel.fromMap(
                            data,
                            docId: docs[i].id,
                          );
                          final id = product.id;
                          final name = product.name;
                          final price = product.price;
                          final shopId = product.shopId;
                          final isBanned =
                              product.status == ProductStatus.removed;

                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: context.colors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isBanned
                                    ? Colors.red.withValues(alpha: 0.4)
                                    : context.colors.border
                                        .withValues(alpha: 0.5),
                                width: 0.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                // Thumbnail / Icon
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: isBanned
                                        ? Colors.red.withValues(alpha: 0.1)
                                        : context.colors.surfaceVariant
                                            .withValues(alpha: 0.5),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: product.imageAssetIds.isNotEmpty
                                      ? AppImage(
                                          product.imageAssetIds.first,
                                          fit: BoxFit.cover,
                                        )
                                      : Icon(
                                          isBanned
                                              ? Icons.block_rounded
                                              : Icons.shopping_bag_rounded,
                                          color: isBanned
                                              ? Colors.red
                                              : AppColors.primary,
                                          size: 24,
                                        ),
                                ),
                                const SizedBox(width: 12),

                                // Product Info
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                          letterSpacing: -0.2,
                                          color: context.colors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Shop: $shopId',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: context.colors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Text(
                                            '৳$price',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF34C759),
                                              fontSize: 13,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding:
                                                const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isBanned
                                                  ? AppColors.destructive
                                                      .withValues(alpha: 0.12)
                                                  : const Color(0xFF34C759)
                                                      .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              isBanned
                                                  ? 'REMOVED'
                                                  : product.status.name.toUpperCase(),
                                              style: TextStyle(
                                                fontSize: 9,
                                                fontWeight: FontWeight.w700,
                                                color: isBanned
                                                    ? AppColors.destructive
                                                    : const Color(0xFF34C759),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                // Actions
                                IconButton(
                                  icon: Icon(
                                    isBanned
                                        ? Icons.settings_backup_restore_rounded
                                        : Icons.block_rounded,
                                    color: isBanned
                                        ? const Color(0xFF34C759)
                                        : Colors.amber.shade800,
                                    size: 20,
                                  ),
                                  tooltip: isBanned
                                      ? 'Restore Product'
                                      : 'Ban & Hide Product',
                                  onPressed: () {
                                    HapticFeedback.lightImpact();
                                    _toggleBan(id, name, isBanned);
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.destructive,
                                    size: 20,
                                  ),
                                  tooltip: 'Delete Permanently from Storage',
                                  onPressed: () {
                                    HapticFeedback.lightImpact();
                                    _confirmDeleteProduct(
                                      id,
                                      name,
                                      product.imageAssetIds,
                                      product.videoUrl,
                                    );
                                  },
                                ),
                              ],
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
      ),
    );
  }

  void _toggleBan(String productId, String name, bool currentlyBanned) {
    final action = currentlyBanned ? 'restore' : 'ban';
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text('${currentlyBanned ? 'Restore' : 'Ban'} Product'),
        content: Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Text(
            currentlyBanned
                ? 'Restore "$name"? Shoppers will be able to view and purchase this product again.'
                : 'Ban and hide "$name"? It will be immediately removed from customer search and shop listings.',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: !currentlyBanned,
            isDefaultAction: currentlyBanned,
            onPressed: () async {
              Navigator.pop(ctx);
              HapticFeedback.mediumImpact();
              try {
                await FirebaseFirestore.instance
                    .collection('products')
                    .doc(productId)
                    .update({
                  'status': currentlyBanned
                      ? ProductStatus.active.name
                      : ProductStatus.removed.name,
                  'isPublic': currentlyBanned,
                });
                if (mounted) {
                  ChawaSnackbar.show(
                    context,
                    message:
                        'Product "$name" is now ${currentlyBanned ? 'active' : 'removed'}.',
                    type: currentlyBanned
                        ? SnackbarType.success
                        : SnackbarType.warning,
                  );
                }
              } catch (e) {
                if (mounted) {
                  ChawaSnackbar.show(
                    context,
                    message: 'Failed to $action product: $e',
                    type: SnackbarType.error,
                  );
                }
              }
            },
            child: Text(
              currentlyBanned ? 'Restore' : 'Ban Product',
              style: TextStyle(
                color: currentlyBanned
                    ? const Color(0xFF34C759)
                    : CupertinoColors.destructiveRed,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteProduct(
    String productId,
    String name,
    List<String> images,
    String? videoUrl,
  ) {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Delete Product Permanently?'),
        content: Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Text(
            'Permanently delete "$name"? This removes the product document and deletes all media from Supabase Storage. This action cannot be undone.',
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
              HapticFeedback.mediumImpact();
              try {
                // Delete image assets from Supabase Storage
                for (final img in images) {
                  await SupabaseStorageService.deleteFromUrl(img);
                }
                if (videoUrl != null && videoUrl.isNotEmpty) {
                  await SupabaseStorageService.deleteFromUrl(videoUrl);
                }
                await FirebaseFirestore.instance
                    .collection('products')
                    .doc(productId)
                    .delete();
                if (mounted) {
                  ChawaSnackbar.show(
                    context,
                    message:
                        'Product "$name" permanently deleted from storage.',
                    type: SnackbarType.success,
                  );
                }
              } catch (e) {
                if (mounted) {
                  ChawaSnackbar.show(
                    context,
                    message: 'Failed to delete: $e',
                    type: SnackbarType.error,
                  );
                }
              }
            },
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );
  }
}
