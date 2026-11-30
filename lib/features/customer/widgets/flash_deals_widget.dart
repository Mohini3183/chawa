import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../data/models/product_model.dart';
import 'package:chawa/app/theme/chawa_colors.dart';
import '../../../core/widgets/chawa_glass_card.dart';
import '../../../core/widgets/app_image.dart';
import '../../../app/theme/app_gradients.dart';



final flashDealsProvider = FutureProvider.autoDispose<List<ProductModel>>((ref) async {
  final snapshot = await FirebaseFirestore.instance
      .collection('products')
      .where('status', isEqualTo: 'active')
      .where('isPublic', isEqualTo: true)
      .limit(40)

      .get();
      
  return snapshot.docs
      .map((doc) => ProductModel.fromMap(doc.data(), docId: doc.id))
      .where((p) => p.hasDiscount)
      .take(10)
      .toList();
});

class FlashDealsWidget extends ConsumerStatefulWidget {
  const FlashDealsWidget({super.key});

  @override
  ConsumerState<FlashDealsWidget> createState() => _FlashDealsWidgetState();
}

class _FlashDealsWidgetState extends ConsumerState<FlashDealsWidget> {
  late Timer _timer;
  late Duration _timeLeft;

  @override
  void initState() {
    super.initState();
    // Simulate a countdown ending at midnight
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _timeLeft = midnight.difference(now);
    
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_timeLeft.inSeconds > 0) {
          _timeLeft = _timeLeft - const Duration(seconds: 1);
        } else {
          // Reset to 24 hours
          _timeLeft = const Duration(hours: 24);
        }
      });
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$hours : $minutes : $seconds';
  }

  @override
  Widget build(BuildContext context) {
    final dealsState = ref.watch(flashDealsProvider);

    return dealsState.when(
      data: (deals) {
        if (deals.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF9500), Color(0xFFFF5E00)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFF9500).withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 16),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Flash Deals',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: context.colors.textPrimary,
                        ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: AppGradients.flashDealTimer,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                        width: 0.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFF3B30).withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.timer_outlined, color: Colors.white, size: 13),
                        const SizedBox(width: 4),
                        Text(
                          _formatDuration(_timeLeft),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 185,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: deals.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final product = deals[index];
                  return ChawaGlassCard(
                    borderRadius: 14,
                    onTap: () => context.push(RoutePaths.productDetails(product.id)),
                    child: SizedBox(
                      width: 126,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Stack(
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    color: context.colors.surfaceVariant,
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                                    image: (product.primaryImageUrl != null &&
                                            product.primaryImageUrl!.isNotEmpty)
                                        ? DecorationImage(
                                            image: appImageProvider(product.primaryImageUrl!),
                                            fit: BoxFit.cover,
                                          )
                                        : null,
                                  ),
                                ),
                                if (product.hasDiscount)
                                  Positioned(
                                    top: 6,
                                    right: 6,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        gradient: AppGradients.flashDealTimer,
                                        borderRadius: BorderRadius.circular(6),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.2),
                                            blurRadius: 4,
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        '-৳${product.discountValue}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '৳${product.finalPrice}',
                                    style: TextStyle(
                                      color: context.isDarkMode
                                          ? AppColors.primaryLight
                                          : AppColors.primary,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (product.hasDiscount)
                                    Text(
                                      '৳${product.price}',
                                      style: TextStyle(
                                        color: context.colors.textTertiary,
                                        fontSize: 10,
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (e, s) => const SizedBox.shrink(),
    );
  }
}
