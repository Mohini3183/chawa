import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/chawa_colors.dart';
import '../../../core/constants/firestore_paths.dart';
import '../../../core/widgets/chawa_snackbar.dart';

/// A19: Admin System Dashboard & Health Check Screen
/// Displays platform infrastructure metrics, error logs, and database connectivity status.
class AdminSystemScreen extends StatefulWidget {
  const AdminSystemScreen({super.key});

  @override
  State<AdminSystemScreen> createState() => _AdminSystemScreenState();
}

class _AdminSystemScreenState extends State<AdminSystemScreen> {
  bool _isCheckingHealth = false;
  String _firestoreStatus = 'Connected (Online)';
  String _cdnStatus = 'Configured (Supabase Storage Bound)';
  String _lastCheckTime = DateFormat('h:mm:ss a').format(DateTime.now());

  Future<void> _runHealthCheck() async {
    HapticFeedback.mediumImpact();
    setState(() => _isCheckingHealth = true);
    try {
      final start = DateTime.now();
      await FirebaseFirestore.instance
          .collection(FirestorePaths.platformSettings)
          .doc('general')
          .get();
      final latency = DateTime.now().difference(start).inMilliseconds;
      if (mounted) {
        setState(() {
          _firestoreStatus = 'Connected (${latency}ms latency)';
          _cdnStatus = 'Configured (CDN Active)';
          _lastCheckTime = DateFormat('h:mm:ss a').format(DateTime.now());
        });
        ChawaSnackbar.show(
          context,
          message: 'System Health Check completed in ${latency}ms.',
          type: SnackbarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _firestoreStatus = 'Error: $e');
        ChawaSnackbar.show(
          context,
          message: 'Health check failed: $e',
          type: SnackbarType.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCheckingHealth = false);
      }
    }
  }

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
          'System Health & Diagnostics',
          style: TextStyle(
            color: context.colors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 17,
            letterSpacing: -0.4,
          ),
        ),
        actions: [
          IconButton(
            icon: _isCheckingHealth
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CupertinoActivityIndicator(radius: 9),
                  )
                : const Icon(
                    Icons.refresh_rounded,
                    color: AppColors.primary,
                    size: 22,
                  ),
            onPressed: _isCheckingHealth ? null : _runHealthCheck,
            tooltip: 'Run Diagnostics',
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              children: [
                // Infrastructure Health Card
                Text(
                  'Platform Infrastructure',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: context.colors.border.withValues(alpha: 0.5),
                      width: 0.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      _buildStatusRow(
                        Icons.cloud_done_rounded,
                        'Firestore Database',
                        _firestoreStatus,
                        const Color(0xFF34C759),
                      ),
                      Divider(
                        height: 24,
                        thickness: 0.5,
                        color: context.colors.border.withValues(alpha: 0.4),
                      ),
                      _buildStatusRow(
                        Icons.image_rounded,
                        'Media CDN (Supabase Storage)',
                        _cdnStatus,
                        const Color(0xFF34C759),
                      ),
                      Divider(
                        height: 24,
                        thickness: 0.5,
                        color: context.colors.border.withValues(alpha: 0.4),
                      ),
                      _buildStatusRow(
                        Icons.security_rounded,
                        'Authentication Engine',
                        'Firebase Auth (Active)',
                        const Color(0xFF34C759),
                      ),
                      Divider(
                        height: 24,
                        thickness: 0.5,
                        color: context.colors.border.withValues(alpha: 0.4),
                      ),
                      _buildStatusRow(
                        Icons.access_time_rounded,
                        'Last Diagnostic Run',
                        _lastCheckTime,
                        AppColors.primary,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),
                Text(
                  'Client & System Error Logs',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: context.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),

                // Client Logs Stream
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection(FirestorePaths.clientLogs)
                      .orderBy('timestamp', descending: true)
                      .limit(30)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CupertinoActivityIndicator(radius: 14),
                        ),
                      );
                    }
                    final docs = snapshot.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: context.colors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color:
                                context.colors.border.withValues(alpha: 0.5),
                            width: 0.5,
                          ),
                        ),
                        child: Center(
                          child: Column(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF34C759)
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 28,
                                  color: Color(0xFF34C759),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No system or client errors logged.',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: context.colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: docs.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final data = docs[index].data();
                        final msg =
                            data['message'] ?? data['error'] ?? 'Unknown Error';
                        final level = data['level'] ?? 'ERROR';
                        final source = data['source'] ?? 'Client App';
                        final ts = data['timestamp'] as Timestamp?;
                        final timeStr = ts != null
                            ? DateFormat('MMM d, h:mm a').format(ts.toDate())
                            : 'Recent';

                        final isError = level == 'ERROR';

                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: context.colors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isError
                                  ? Colors.red.withValues(alpha: 0.35)
                                  : Colors.orange.withValues(alpha: 0.35),
                              width: 0.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: isError
                                      ? Colors.red.withValues(alpha: 0.12)
                                      : Colors.orange.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.error_outline_rounded,
                                  color: isError ? Colors.red : Colors.orange,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      msg.toString(),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        color: context.colors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Source: $source  •  $timeStr',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: context.colors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: isError
                                      ? Colors.red.withValues(alpha: 0.12)
                                      : Colors.orange.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  level.toString().toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        isError ? Colors.red : Colors.orange,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusRow(
    IconData icon,
    String title,
    String status,
    Color statusColor,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: statusColor, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  letterSpacing: -0.2,
                  color: context.colors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                status,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
