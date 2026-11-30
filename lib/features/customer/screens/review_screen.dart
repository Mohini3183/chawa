import 'dart:ui';
import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../data/models/review_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/review_repository.dart';
import '../providers/product_details_provider.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// Screen for customers to leave a review after an order is delivered (Apple HIG Polished).
class ReviewScreen extends ConsumerStatefulWidget {
  final String orderId;
  final String productId;
  final String shopId;

  const ReviewScreen({
    super.key,
    required this.orderId,
    required this.productId,
    required this.shopId,
  });

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  int _rating = 5;
  final _commentController = TextEditingController();
  bool _isSubmitting = false;

  String get _ratingLabel {
    switch (_rating) {
      case 1:
        return 'Poor';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Very Good';
      case 5:
        return 'Excellent!';
      default:
        return 'Rate your product';
    }
  }

  Future<void> _submitReview() async {
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) return;

    HapticFeedback.mediumImpact();
    setState(() => _isSubmitting = true);

    try {
      final review = ReviewModel(
        id: '',
        orderId: widget.orderId,
        productId: widget.productId,
        shopId: widget.shopId,
        customerId: user.uid,
        customerSnapshot: {
          'name': user.displayName ?? user.phoneNumber ?? 'Chawa Customer',
        },
        rating: _rating,
        comment: _commentController.text.trim().isEmpty
            ? null
            : _commentController.text.trim(),
        createdAt: DateTime.now(),
      );

      final repo = ref.read(reviewRepositoryProvider);
      final result = await repo.submitReview(review);

      if (result.isSuccess) {
        ref.invalidate(productDetailsProvider(widget.productId));
        ref.invalidate(productReviewsProvider(widget.productId));
        if (mounted) {
          ChawaSnackbar.show(
            context,
            message: 'Thank you! Your product review has been published.',
            type: SnackbarType.success,
          );
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(RoutePaths.customerOrderHistory);
          }
        }
      } else {
        throw Exception(result.error);
      }
    } catch (e) {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Error submitting review: $e',
          type: SnackbarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(RoutePaths.customerOrderHistory);
                    }
                  },
                ),
                title: Text(
                  'Write a Review',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    letterSpacing: -0.4,
                    color: context.colors.textPrimary,
                  ),
                ),
                centerTitle: true,
              ),
            ),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top + kToolbarHeight + 20,
              bottom: MediaQuery.paddingOf(context).bottom + 24,
              left: AppSpacing.lg,
              right: AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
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
                    Icons.rate_review_rounded,
                    size: 38,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'How was your product?',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: context.colors.textPrimary,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your review helps other buyers discover quality products.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: context.colors.textSecondary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),

                // Star Rating Capsule
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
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
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (index) {
                          final isSelected = index < _rating;
                          return IconButton(
                            iconSize: 42,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            icon: Icon(
                              isSelected
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: isSelected
                                  ? const Color(0xFFFFB800)
                                  : context.colors.textTertiary,
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() => _rating = index + 1);
                            },
                          );
                        }),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _ratingLabel,
                        style: const TextStyle(
                          color: Color(0xFFFFB800),
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Feedback Inset Text Card
                Container(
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
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: _commentController,
                    maxLines: 5,
                    style: TextStyle(
                      color: context.colors.textPrimary,
                      fontSize: 15,
                    ),
                    decoration: InputDecoration(
                      hintText:
                          'Share what you liked or disliked about this product (optional)...',
                      hintStyle: TextStyle(
                        color: context.colors.textTertiary,
                        fontSize: 14,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // Submit Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _isSubmitting ? null : _submitReview,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _isSubmitting
                        ? const CupertinoActivityIndicator(
                            color: Colors.white,
                            radius: 11,
                          )
                        : const Text(
                            'Submit Review',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              letterSpacing: -0.3,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
