import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/firestore_paths.dart';
import '../../../data/models/enums/user_role.dart';
import '../../../data/models/enums/account_status.dart';
import '../../../data/models/enums/verification_status.dart';

/// C1: Splash / Bootstrap Screen
///
/// Initializes the app and routes correctly based on:
/// 1. First launch → Onboarding
/// 2. Not signed in → Welcome/Login
/// 3. Signed in → Route by role and status
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  String? _errorMessage;
  bool _isRetrying = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
    _controller.forward();
    _initializeAndRoute();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _initializeAndRoute() async {
    setState(() {
      _errorMessage = null;
      _isRetrying = false;
    });

    try {
      // Small delay for the splash animation
      await Future.delayed(const Duration(milliseconds: 1500));

      if (!mounted) return;

      // Check onboarding
      final prefs = await SharedPreferences.getInstance();
      final onboardingComplete =
          prefs.getBool(AppConstants.onboardingCompleteKey) ?? false;

      // Check auth state
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        if (!mounted) return;
        if (!onboardingComplete) {
          context.go(RoutePaths.onboarding);
        } else {
          // Guest Mode: Allow unauthenticated users to enter the Customer Shell
          context.go(RoutePaths.customerHome);
        }
        return;
      }

      // Signed in: fetch user document
      final userDoc = await FirebaseFirestore.instance
          .collection(FirestorePaths.users)
          .doc(user.uid)
          .get();

      if (!mounted) return;

      if (!userDoc.exists) {
        // Broken account: sign out and go to welcome
        await FirebaseAuth.instance.signOut();
        if (!mounted) return;
        context.go(RoutePaths.welcome);
        return;
      }

      final userData = userDoc.data()!;
      final role = UserRole.fromString(
        userData['role'] as String? ?? 'customer',
      );
      final status = AccountStatus.fromString(
        userData['accountStatus'] as String? ?? 'active',
      );

      // Route by role and status
      _routeByRoleAndStatus(role, status, userData);
    } catch (e, st) {
      debugPrint('SPLASH ERROR: $e');
      debugPrint('SPLASH STACKTRACE: $st');
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to initialize: $e';
      });
    }
  }

  void _routeByRoleAndStatus(
    UserRole role,
    AccountStatus status,
    Map<String, dynamic> userData,
  ) {
    if (!mounted) return;

    if (status == AccountStatus.deleted) {
      FirebaseAuth.instance.signOut();
      context.go(RoutePaths.welcome);
      return;
    }

    if (status == AccountStatus.suspended || status == AccountStatus.disabled) {
      context.go(RoutePaths.restricted);
      return;
    }

    switch (role) {
      case UserRole.customer:
        if (status == AccountStatus.active) {
          context.go(RoutePaths.customerHome);
        } else {
          context.go(RoutePaths.welcome);
        }
        break;

      case UserRole.seller:
        final verificationStatus = userData['verificationStatus'] as String?;
        if (verificationStatus != null) {
          final vStatus = VerificationStatus.fromString(verificationStatus);
          if (vStatus.isApproved && status == AccountStatus.active) {
            context.go(RoutePaths.sellerDashboard);
            return;
          }
        }
        // Pending/draft/rejected seller
        context.go(RoutePaths.sellerVerification);
        break;

      case UserRole.rider:
        if (status == AccountStatus.active) {
          context.go(RoutePaths.riderDashboard);
        } else if (status == AccountStatus.pending) {
          context.go(RoutePaths.riderPendingStatus);
        } else {
          context.go(RoutePaths.restricted);
        }
        break;

      case UserRole.admin:
        if (status == AccountStatus.active) {
          context.go(RoutePaths.adminDashboard);
        } else {
          context.go(RoutePaths.restricted);
        }
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.2,
            colors: [
              AppColors.primaryLight,
              AppColors.primary,
              AppColors.primaryDark,
            ],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 3),

                // Logo and branding
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _fadeAnimation.value,
                      child: Transform.scale(
                        scale: _scaleAnimation.value,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 124,
                              height: 124,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(28),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.18),
                                    blurRadius: 30,
                                    offset: const Offset(0, 10),
                                  ),
                                  BoxShadow(
                                    color: Colors.white.withValues(alpha: 0.12),
                                    blurRadius: 15,
                                    spreadRadius: -2,
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(28),
                                child: Image.asset(
                                  'assets/images/logo.png',
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),

                            const Text(
                              'Chawa',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 48,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -1.5,
                              ),
                            ),

                            const SizedBox(height: 8),

                            Text(
                              AppConstants.appTagline,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                const Spacer(flex: 2),

                // Loading or error
                if (_errorMessage != null) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                        width: 0.8,
                      ),
                    ),
                    child: TextButton.icon(
                      onPressed: _isRetrying
                          ? null
                          : () {
                              setState(() => _isRetrying = true);
                              _initializeAndRoute();
                            },
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      label: const Text(
                        'Retry',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  Container(
                    width: 40,
                    height: 40,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                ],

                const SizedBox(height: 48),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

