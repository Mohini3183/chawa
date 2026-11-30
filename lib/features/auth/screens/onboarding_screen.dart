import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/app_constants.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// C2: Onboarding Screen (4 slides) with Apple HIG aesthetics
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_OnboardingSlide> _slides = const [
    _OnboardingSlide(
      icon: Icons.verified_user_rounded,
      title: 'Verified Sellers Only',
      description:
          'Every seller on Chawa goes through a rigorous verification process. Shop with complete confidence knowing you\'re buying from trusted, authentic businesses.',
      accentColor: AppColors.primary,
    ),
    _OnboardingSlide(
      icon: Icons.shopping_bag_rounded,
      title: 'Shop, Chat & Order',
      description:
          'Browse curated local products, chat directly with verified sellers in real-time, and place orders smoothly: all within one cohesive marketplace.',
      accentColor: AppColors.accent,
    ),
    _OnboardingSlide(
      icon: Icons.play_circle_fill_rounded,
      title: 'Discover Through Videos',
      description:
          'Experience interactive, authentic short product video reels from real sellers. See actual products and quality before you decide.',
      accentColor: AppColors.primaryLight,
    ),
    _OnboardingSlide(
      icon: Icons.local_shipping_rounded,
      title: 'Track Your Delivery',
      description:
          'Follow your order step-by-step from seller packaging to your doorstep with Chawa\'s dedicated delivery fleet and live status updates.',
      accentColor: AppColors.success,
    ),
  ];


  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.onboardingCompleteKey, true);
    if (mounted) {
      context.go(RoutePaths.welcome);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentSlide = _slides[_currentPage];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxHeight < 200 || constraints.maxWidth < 100) {
            return const SizedBox.shrink();
          }

          final isCompact = constraints.maxHeight < 620;
          final iconBoxSize = isCompact ? 84.0 : 130.0;
          final iconSize = isCompact ? 40.0 : 62.0;
          final spacingAfterIcon = isCompact ? 20.0 : 48.0;
          final buttonHeight = isCompact ? 44.0 : 52.0;

          return SafeArea(
            child: Column(
              children: [
                // Top Bar: Skip button
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: isCompact ? AppSpacing.xs : AppSpacing.sm,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Brand indicator pill
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.black.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.black.withValues(alpha: 0.05),
                        width: 0.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: currentSlide.accentColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Step ${_currentPage + 1} of ${_slides.length}',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: context.colors.textSecondary,
                                letterSpacing: 0.2,
                              ),
                        ),
                      ],
                    ),
                  ),

                  // Skip Action
                  TextButton(
                    onPressed: _completeOnboarding,
                    style: TextButton.styleFrom(
                      foregroundColor: context.colors.textSecondary,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text(
                      'Skip',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),

            // Page content
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                physics: const BouncingScrollPhysics(),
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xxl,
                    ),
                    child: Center(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Apple HIG Squircle Icon Container
                              Container(
                                width: iconBoxSize,
                                height: iconBoxSize,
                                decoration: BoxDecoration(
                                  color: slide.accentColor.withValues(
                                    alpha: isDark ? 0.16 : 0.10,
                                  ),
                                  borderRadius: BorderRadius.circular(isCompact ? 24 : 36),
                                  border: Border.all(
                                    color: slide.accentColor.withValues(
                                      alpha: isDark ? 0.35 : 0.22,
                                    ),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: slide.accentColor.withValues(
                                        alpha: isDark ? 0.25 : 0.14,
                                      ),
                                      blurRadius: isCompact ? 18 : 32,
                                      offset: Offset(0, isCompact ? 8 : 14),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Icon(
                                    slide.icon,
                                    size: iconSize,
                                    color: slide.accentColor,
                                  ),
                                ),
                              ),
                              SizedBox(height: spacingAfterIcon),

                              // Title with refined typography
                              Text(
                                slide.title,
                                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.5,
                                    ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),

                              // Description with comfortable reading flow
                              Text(
                                slide.description,
                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                      color: context.colors.textSecondary,
                                      height: 1.55,
                                      letterSpacing: -0.1,
                                    ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Dots indicator (Apple HIG Pill-style)
            Padding(
              padding: EdgeInsets.symmetric(
                vertical: isCompact ? AppSpacing.xs : AppSpacing.md,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _slides.length,
                    (index) {
                      final isSelected = _currentPage == index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.fastOutSlowIn,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: isSelected ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? _slides[_currentPage].accentColor
                              : context.colors.divider.withValues(alpha: isDark ? 0.4 : 0.6),
                          borderRadius: BorderRadius.circular(4),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: _slides[_currentPage].accentColor.withValues(alpha: 0.35),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // Bottom Navigation Actions
            Padding(
              padding: EdgeInsets.all(isCompact ? AppSpacing.md : AppSpacing.lg),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Row(
                    children: [
                      // Back Button
                      if (_currentPage > 0) ...[
                        Expanded(
                          flex: 2,
                          child: OutlinedButton(
                            onPressed: () {
                              _pageController.previousPage(
                                duration: const Duration(milliseconds: 320),
                                curve: Curves.easeInOutCubic,
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              minimumSize: Size.fromHeight(buttonHeight),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              side: BorderSide(
                                color: context.colors.divider,
                                width: 1,
                              ),
                            ),
                            child: const Text(
                              'Back',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                      ],

                      // Next / Get Started Primary Button
                      Expanded(
                        flex: _currentPage > 0 ? 3 : 5,
                        child: ElevatedButton(
                          onPressed: () {
                            if (_currentPage == _slides.length - 1) {
                              _completeOnboarding();
                            } else {
                              _pageController.nextPage(
                                duration: const Duration(milliseconds: 320),
                                curve: Curves.easeInOutCubic,
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: currentSlide.accentColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: Size.fromHeight(buttonHeight),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            shadowColor: currentSlide.accentColor.withValues(alpha: 0.3),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _currentPage == _slides.length - 1
                                    ? 'Get Started'
                                    : 'Next',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                _currentPage == _slides.length - 1
                                    ? Icons.check_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  ),
);
  }
}

class _OnboardingSlide {
  final IconData icon;
  final String title;
  final String description;
  final Color accentColor;

  const _OnboardingSlide({
    required this.icon,
    required this.title,
    required this.description,
    required this.accentColor,
  });
}

