import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/chawa_colors.dart';
import '../../../core/widgets/chawa_snackbar.dart';
import '../../../data/models/complaint_model.dart';
import '../../../data/models/enums/complaint_status.dart';
import '../../../data/repositories/complaint_repository.dart';

/// A18: Admin Help Desk & Support Ticket Queue Screen
/// Allows administrators to review user support tickets, complaints, and resolve disputes.
class AdminHelpDeskScreen extends ConsumerStatefulWidget {
  const AdminHelpDeskScreen({super.key});

  @override
  ConsumerState<AdminHelpDeskScreen> createState() =>
      _AdminHelpDeskScreenState();
}

class _AdminHelpDeskScreenState extends ConsumerState<AdminHelpDeskScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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
          'Help Desk & Disputes',
          style: TextStyle(
            color: context.colors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 17,
            letterSpacing: -0.4,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: context.colors.border.withValues(alpha: 0.5),
                  width: 0.5,
                ),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: AppColors.primary,
              unselectedLabelColor: context.colors.textSecondary,
              indicatorColor: AppColors.primary,
              indicatorWeight: 2.5,
              indicatorSize: TabBarIndicatorSize.tab,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
              onTap: (index) => HapticFeedback.selectionClick(),
              tabs: const [
                Tab(text: 'Support Tickets'),
                Tab(text: 'Reported Content'),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: TabBarView(
              controller: _tabController,
              children: [_buildTicketsTab(), _buildReportsTab()],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTicketsTab() {
    return StreamBuilder<List<ComplaintModel>>(
      stream: ref.watch(complaintRepositoryProvider).streamSupportTickets(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CupertinoActivityIndicator(radius: 14),
          );
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                'Error: ${snapshot.error}',
                style: const TextStyle(color: AppColors.destructive),
              ),
            ),
          );
        }

        final tickets = snapshot.data ?? [];
        if (tickets.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: context.colors.surfaceVariant.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.mark_email_read_outlined,
                    size: 28,
                    color: context.colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'No active support tickets.',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                    color: context.colors.textPrimary,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          itemCount: tickets.length,
          separatorBuilder: (ctx, i) => const SizedBox(height: 12),
          itemBuilder: (ctx, i) {
            final ticket = tickets[i];
            final isResolved = ticket.status == ComplaintStatus.resolved;

            return Container(
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isResolved
                      ? context.colors.border.withValues(alpha: 0.5)
                      : Colors.orange.withValues(alpha: 0.4),
                  width: 0.5,
                ),
              ),
              child: Theme(
                data: Theme.of(context).copyWith(
                  dividerColor: Colors.transparent,
                ),
                child: ExpansionTile(
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isResolved
                          ? const Color(0xFF34C759).withValues(alpha: 0.12)
                          : Colors.orange.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isResolved
                          ? Icons.check_circle_rounded
                          : Icons.pending_actions_rounded,
                      color: isResolved
                          ? const Color(0xFF34C759)
                          : Colors.orange.shade800,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    ticket.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      letterSpacing: -0.2,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'By ${ticket.reportedBy}  •  ${DateFormat('MMM d, h:mm a').format(ticket.createdAt)}  •  ${ticket.status.displayName.toUpperCase()}',
                    style: TextStyle(
                      fontSize: 11,
                      color: context.colors.textSecondary,
                    ),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Divider(
                            height: 1,
                            thickness: 0.5,
                            color: context.colors.border.withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Description:',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: context.colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ticket.description,
                            style: TextStyle(
                              color: context.colors.textSecondary,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (!isResolved)
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF34C759),
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Mark Resolved',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  onPressed: () async {
                                    HapticFeedback.mediumImpact();
                                    final repo = ref.read(
                                      complaintRepositoryProvider,
                                    );
                                    final result = await repo.updateStatus(
                                      id: ticket.id,
                                      sourceType: ticket.sourceType,
                                      status: ComplaintStatus.resolved,
                                    );
                                    if (context.mounted) {
                                      ChawaSnackbar.show(
                                        context,
                                        message: result.isSuccess
                                            ? 'Ticket resolved & audit logged'
                                            : 'Failed: ${result.error}',
                                        type: result.isSuccess
                                            ? SnackbarType.success
                                            : SnackbarType.error,
                                      );
                                    }
                                  },
                                )
                              else
                                OutlinedButton.icon(
                                  icon: const Icon(Icons.refresh_rounded,
                                      size: 16),
                                  label: const Text(
                                    'Reopen Ticket',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: context.colors.textPrimary,
                                    side: BorderSide(
                                      color: context.colors.border
                                          .withValues(alpha: 0.6),
                                      width: 0.8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                  ),
                                  onPressed: () async {
                                    HapticFeedback.selectionClick();
                                    final repo = ref.read(
                                      complaintRepositoryProvider,
                                    );
                                    final result = await repo.updateStatus(
                                      id: ticket.id,
                                      sourceType: ticket.sourceType,
                                      status: ComplaintStatus.open,
                                    );
                                    if (context.mounted) {
                                      ChawaSnackbar.show(
                                        context,
                                        message: result.isSuccess
                                            ? 'Ticket reopened'
                                            : 'Failed: ${result.error}',
                                        type: result.isSuccess
                                            ? SnackbarType.success
                                            : SnackbarType.error,
                                      );
                                    }
                                  },
                                ),
                            ],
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
    );
  }

  Widget _buildReportsTab() {
    return StreamBuilder<List<ComplaintModel>>(
      stream: ref.watch(complaintRepositoryProvider).streamReports(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CupertinoActivityIndicator(radius: 14),
          );
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                'Error: ${snapshot.error}',
                style: const TextStyle(color: AppColors.destructive),
              ),
            ),
          );
        }

        final reports = snapshot.data ?? [];
        if (reports.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: context.colors.surfaceVariant.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.report_gmailerrorred_rounded,
                    size: 28,
                    color: context.colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'No reported content.',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                    color: context.colors.textPrimary,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          itemCount: reports.length,
          separatorBuilder: (ctx, i) => const SizedBox(height: 12),
          itemBuilder: (ctx, i) {
            final report = reports[i];
            final isResolved = report.status == ComplaintStatus.resolved;

            return Container(
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isResolved
                      ? context.colors.border.withValues(alpha: 0.5)
                      : Colors.orange.withValues(alpha: 0.4),
                  width: 0.5,
                ),
              ),
              child: Theme(
                data: Theme.of(context).copyWith(
                  dividerColor: Colors.transparent,
                ),
                child: ExpansionTile(
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isResolved
                          ? const Color(0xFF34C759).withValues(alpha: 0.12)
                          : Colors.orange.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isResolved
                          ? Icons.check_circle_rounded
                          : Icons.warning_amber_rounded,
                      color: isResolved
                          ? const Color(0xFF34C759)
                          : Colors.orange.shade800,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    report.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      letterSpacing: -0.2,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'By ${report.reportedBy} vs ${report.target}',
                    style: TextStyle(
                      fontSize: 11,
                      color: context.colors.textSecondary,
                    ),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Divider(
                            height: 1,
                            thickness: 0.5,
                            color: context.colors.border.withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Description:',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: context.colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            report.description,
                            style: TextStyle(
                              color: context.colors.textSecondary,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (!isResolved)
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF34C759),
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Mark Resolved',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  onPressed: () async {
                                    HapticFeedback.mediumImpact();
                                    final repo = ref.read(
                                      complaintRepositoryProvider,
                                    );
                                    final result = await repo.updateStatus(
                                      id: report.id,
                                      sourceType: report.sourceType,
                                      status: ComplaintStatus.resolved,
                                    );
                                    if (context.mounted) {
                                      ChawaSnackbar.show(
                                        context,
                                        message: result.isSuccess
                                            ? 'Report resolved'
                                            : 'Failed: ${result.error}',
                                        type: result.isSuccess
                                            ? SnackbarType.success
                                            : SnackbarType.error,
                                      );
                                    }
                                  },
                                )
                              else
                                OutlinedButton.icon(
                                  icon: const Icon(Icons.refresh_rounded,
                                      size: 16),
                                  label: const Text(
                                    'Reopen Report',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: context.colors.textPrimary,
                                    side: BorderSide(
                                      color: context.colors.border
                                          .withValues(alpha: 0.6),
                                      width: 0.8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                  ),
                                  onPressed: () async {
                                    HapticFeedback.selectionClick();
                                    final repo = ref.read(
                                      complaintRepositoryProvider,
                                    );
                                    final result = await repo.updateStatus(
                                      id: report.id,
                                      sourceType: report.sourceType,
                                      status: ComplaintStatus.open,
                                    );
                                    if (context.mounted) {
                                      ChawaSnackbar.show(
                                        context,
                                        message: result.isSuccess
                                            ? 'Report reopened'
                                            : 'Failed: ${result.error}',
                                        type: result.isSuccess
                                            ? SnackbarType.success
                                            : SnackbarType.error,
                                      );
                                    }
                                  },
                                ),
                            ],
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
    );
  }
}
