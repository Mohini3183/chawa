import 'dart:ui';
import 'package:chawa/core/widgets/chawa_snackbar.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/firestore_paths.dart';
import 'package:chawa/app/theme/chawa_colors.dart';

/// C25: Customer Help & Support Screen (Apple HIG Polished)
/// Features: FAQs, contact options (chat, email, hotline), dispute initiation, delivery policy links.
class CustomerHelpScreen extends StatelessWidget {
  const CustomerHelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top + kToolbarHeight + 16;
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 32;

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
                centerTitle: true,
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
                title: Text(
                  'Help & Support',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                    letterSpacing: -0.4,
                    color: context.colors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: EdgeInsets.only(
              top: topPadding,
              bottom: bottomPadding,
              left: AppSpacing.lg,
              right: AppSpacing.lg,
            ),
            children: [
              // Contact Support Options Card (Apple HIG Inset Grouped Surface)
              Container(
                padding: const EdgeInsets.all(20),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'We\'re here to help you 24/7',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        letterSpacing: -0.4,
                        color: context.colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Connect with our support team or browse FAQs below.',
                      style: TextStyle(
                        color: context.colors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: FilledButton.icon(
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                context.push(RoutePaths.globalChatList);
                              },
                              icon: const Icon(
                                Icons.chat_bubble_rounded,
                                size: 18,
                              ),
                              label: const Text(
                                'Live Chat',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                _showContactModal(
                                  context,
                                  'Customer Hotline',
                                  'Call us at 16263 or +880 1700-000000 (9 AM - 10 PM BD Time).',
                                );
                              },
                              icon: const Icon(
                                Icons.phone_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              label: const Text(
                                'Hotline',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                backgroundColor: context.colors.primarySurface,
                                side: BorderSide(
                                  color: context.colors.border.withValues(alpha: 0.6),
                                  width: 0.5,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          _showContactModal(
                            context,
                            'Email Support',
                            'Send your queries to support@chawa.com.bd. We reply within 24 hours.',
                          );
                        },
                        icon: const Icon(
                          Icons.mail_rounded,
                          size: 18,
                        ),
                        label: const Text(
                          'Email Support (support@chawa.com.bd)',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: context.colors.textPrimary,
                          backgroundColor: context.colors.surfaceVariant,
                          side: BorderSide(
                            color: context.colors.border.withValues(alpha: 0.6),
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
              const SizedBox(height: 28),

              // Dispute / Order Help
              Text(
                'Order Issues & Disputes',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: context.colors.textPrimary,
                    ),
              ),
              const SizedBox(height: 12),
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
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.report_problem_rounded,
                      color: AppColors.warning,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Initiate an Order Dispute',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: Text(
                    'Report missing items, damaged products, or delivery delays.',
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textSecondary,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: context.colors.textTertiary,
                    size: 20,
                  ),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    _showDisputeModal(context);
                  },
                ),
              ),
              const SizedBox(height: 12),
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
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.support_agent_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Submit a Support Ticket',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  subtitle: Text(
                    'Get help with account, billing, or technical issues.',
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colors.textSecondary,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: context.colors.textTertiary,
                    size: 20,
                  ),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    _showSupportTicketModal(context);
                  },
                ),
              ),
              const SizedBox(height: 28),

              // FAQs
              Text(
                'Frequently Asked Questions',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: context.colors.textPrimary,
                    ),
              ),
              const SizedBox(height: 12),
              _buildFaqItem(
                context,
                'How do I track my order?',
                'Once your order is confirmed, go to "My Orders" and select your active order. You will see real-time updates and the rider\'s location once they pick up your items.',
              ),
              _buildFaqItem(
                context,
                'What if an item is missing or damaged?',
                'If there is an issue with your order, please open a dispute within 24 hours of delivery. Go to your Order Details and tap "Report Issue". Our support team will investigate and process a refund or replacement.',
              ),
              _buildFaqItem(
                context,
                'Can I return an item?',
                'Returns are accepted for specific categories (like electronics or fashion) within 7 days if the item is unused and in original packaging. Food items and perishables are generally not returnable unless spoiled upon delivery.',
              ),
              _buildFaqItem(
                context,
                'How are refunds processed?',
                'Refunds for canceled or disputed orders are automatically credited back to your original payment method (e.g., bKash, card) within 3-5 business days.',
              ),
              const SizedBox(height: 28),

              // Policies
              Text(
                'Policies & Guidelines',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: context.colors.textPrimary,
                    ),
              ),
              const SizedBox(height: 12),
              _buildPolicyLink(
                context,
                'Delivery Policy',
                'Standard delivery takes 30-45 minutes in Dhaka and 1-2 days nationwide.',
              ),
              _buildPolicyLink(
                context,
                'Terms of Service',
                'Read our complete terms and rules for using the Chawa platform.',
              ),
              _buildPolicyLink(
                context,
                'Privacy Policy',
                'Learn how we protect your personal data and payment information.',
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFaqItem(BuildContext context, String question, String answer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.colors.border.withValues(alpha: 0.6),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(
          question,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: context.colors.textPrimary,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            answer,
            style: TextStyle(
              color: context.colors.textSecondary,
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPolicyLink(BuildContext context, String title, String summary) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.colors.border.withValues(alpha: 0.6),
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Text(
          summary,
          style: TextStyle(fontSize: 12, color: context.colors.textSecondary),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          size: 20,
          color: context.colors.textTertiary,
        ),
        onTap: () {
          HapticFeedback.lightImpact();
          _showContactModal(context, title, summary);
        },
      ),
    );
  }

  void _showContactModal(BuildContext context, String title, String content) {
    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title),
        content: Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Text(content),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showDisputeModal(BuildContext context) {
    final orderIdController = TextEditingController();
    final detailsController = TextEditingController();

    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Initiate Dispute'),
        content: Padding(
          padding: const EdgeInsets.only(top: 14.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CupertinoTextField(
                controller: orderIdController,
                placeholder: 'Order ID (e.g. ORD-12345)',
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: CupertinoColors.extraLightBackgroundGray,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: 10),
              CupertinoTextField(
                controller: detailsController,
                maxLines: 3,
                placeholder: 'What went wrong with this order?',
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: CupertinoColors.extraLightBackgroundGray,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ],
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
              final orderId = orderIdController.text.trim();
              final desc = detailsController.text.trim();
              if (orderId.isEmpty || desc.isEmpty) {
                ChawaSnackbar.show(
                  context,
                  message: 'Please fill all required fields.',
                  type: SnackbarType.error,
                );
                return;
              }

              Navigator.pop(ctx);

              try {
                final user = FirebaseAuth.instance.currentUser;
                final ticketId =
                    'TICK-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

                await FirebaseFirestore.instance
                    .collection(FirestorePaths.supportTickets)
                    .doc(ticketId)
                    .set({
                  'customerId': user?.uid,
                  'subject': 'Dispute for Order #$orderId',
                  'description': desc,
                  'status': 'open',
                  'createdAt': FieldValue.serverTimestamp(),
                  'updatedAt': FieldValue.serverTimestamp(),
                });

                await FirebaseFirestore.instance
                    .collection(FirestorePaths.complaints)
                    .doc(ticketId)
                    .set({
                  'reporterId': user?.uid,
                  'reporterName': user?.displayName ?? 'Customer',
                  'reporterRole': 'customer',
                  'targetId': orderId,
                  'targetName': 'Order #$orderId',
                  'targetType': 'order',
                  'category': 'Order Dispute',
                  'subject': 'Dispute for Order #$orderId',
                  'description': desc,
                  'status': 'open',
                  'createdAt': FieldValue.serverTimestamp(),
                  'updatedAt': FieldValue.serverTimestamp(),
                });

                if (context.mounted) {
                  ChawaSnackbar.show(
                    context,
                    message: 'Dispute ticket submitted to Admin.',
                    type: SnackbarType.success,
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ChawaSnackbar.show(
                    context,
                    message: 'Failed to submit ticket: $e',
                    type: SnackbarType.error,
                  );
                }
              }
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  void _showSupportTicketModal(BuildContext context) {
    final subjectController = TextEditingController();
    final detailsController = TextEditingController();

    showCupertinoDialog(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Submit Support Ticket'),
        content: Padding(
          padding: const EdgeInsets.only(top: 14.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CupertinoTextField(
                controller: subjectController,
                placeholder: 'Subject (e.g. Account Issue)',
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: CupertinoColors.extraLightBackgroundGray,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: 10),
              CupertinoTextField(
                controller: detailsController,
                maxLines: 3,
                placeholder: 'How can our support team assist you?',
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: CupertinoColors.extraLightBackgroundGray,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ],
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
              final subject = subjectController.text.trim();
              final desc = detailsController.text.trim();
              if (subject.isEmpty || desc.isEmpty) {
                ChawaSnackbar.show(
                  context,
                  message: 'Please fill all required fields.',
                  type: SnackbarType.error,
                );
                return;
              }

              Navigator.pop(ctx);

              try {
                final user = FirebaseAuth.instance.currentUser;
                final ticketId =
                    'TICK-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
                await FirebaseFirestore.instance
                    .collection(FirestorePaths.supportTickets)
                    .doc(ticketId)
                    .set({
                  'customerId': user?.uid,
                  'subject': subject,
                  'description': desc,
                  'status': 'open',
                  'createdAt': FieldValue.serverTimestamp(),
                  'updatedAt': FieldValue.serverTimestamp(),
                });

                await FirebaseFirestore.instance
                    .collection(FirestorePaths.complaints)
                    .doc(ticketId)
                    .set({
                  'reporterId': user?.uid,
                  'reporterName': user?.displayName ?? 'Customer',
                  'reporterRole': 'customer',
                  'targetId': 'platform_support',
                  'targetName': subject,
                  'targetType': 'support',
                  'category': 'Support Ticket',
                  'subject': subject,
                  'description': desc,
                  'status': 'open',
                  'createdAt': FieldValue.serverTimestamp(),
                  'updatedAt': FieldValue.serverTimestamp(),
                });

                if (context.mounted) {
                  ChawaSnackbar.show(
                    context,
                    message: 'Support ticket submitted successfully.',
                    type: SnackbarType.success,
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ChawaSnackbar.show(
                    context,
                    message: 'Failed to submit support ticket: $e',
                    type: SnackbarType.error,
                  );
                }
              }
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }
}
