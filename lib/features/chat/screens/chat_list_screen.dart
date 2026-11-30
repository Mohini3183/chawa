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
import '../../../data/repositories/auth_repository.dart';
import '../../../core/widgets/chawa_skeleton.dart';
import '../providers/chat_providers.dart';
import '../widgets/chat_sticker_picker.dart';

import '../../customer/screens/ai_search_screen.dart';

/// C37: Chat List Screen
/// Displays a list of all active conversations and AI shopping concierge following Apple HIG standards.
class ChatListScreen extends ConsumerStatefulWidget {
  const ChatListScreen({super.key});

  @override
  ConsumerState<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends ConsumerState<ChatListScreen> {
  int _selectedSegment = 0; // 0: Direct Chats, 1: Chawa AI Concierge

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authRepositoryProvider).currentUser;
    final threadsState = ref.watch(userChatThreadsProvider);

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
              final uriPath = GoRouterState.of(context).uri.toString();
              if (uriPath.startsWith('/seller')) {
                context.go(RoutePaths.sellerDashboard);
              } else if (uriPath.startsWith('/rider')) {
                context.go(RoutePaths.riderDashboard);
              } else if (uriPath.startsWith('/admin')) {
                context.go(RoutePaths.adminDashboard);
              } else {
                context.go(RoutePaths.customerHome);
              }
            }
          },
        ),
        title: Text(
          'Messages',
          style: TextStyle(
            color: context.colors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 17,
            letterSpacing: -0.4,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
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
                          Icons.chat_bubble_outline_rounded,
                          size: 15,
                          color: _selectedSegment == 0
                              ? AppColors.primary
                              : context.colors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Direct Chats',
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
                          'Chawa AI Concierge',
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
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: _selectedSegment == 1
                ? const AiSearchScreen(embedded: true)
                : threadsState.when(
                    data: (threads) {
                      return ListView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.md,
                        ),
                        children: [
                          // Apple HIG Luxury Concierge Hero Card
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.mediumImpact();
                              setState(() => _selectedSegment = 1);
                            },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 14),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    AppColors.primary.withValues(alpha: 0.12),
                                    AppColors.primary.withValues(alpha: 0.03),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppColors.primary.withValues(alpha: 0.25),
                                  width: 0.8,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.auto_awesome_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              'Chawa AI Concierge',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: -0.2,
                                                color:
                                                    context.colors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.primary
                                                    .withValues(alpha: 0.15),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: const Text(
                                                '24/7 AI',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.primary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          'Product recommendations, price finding & shopping advice.',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: context.colors.textSecondary,
                                            height: 1.25,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 14,
                                    color: context.colors.textTertiary,
                                  ),
                                ],
                              ),
                            ),
                          ),

                          if (threads.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 40),
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 60,
                                      height: 60,
                                      decoration: BoxDecoration(
                                        color: context.colors.surfaceVariant
                                            .withValues(alpha: 0.5),
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                      child: Icon(
                                        Icons.chat_bubble_outline_rounded,
                                        size: 30,
                                        color: context.colors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      'No store messages yet',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -0.3,
                                        color: context.colors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Conversations with sellers and riders will appear here.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: context.colors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            ...threads.map((thread) {

                    // Find the other participant's details
                    final otherUserId = thread.participantIds.firstWhere(
                      (id) => id != currentUser?.uid,
                      orElse: () => '',
                    );

                    final otherUserDetails =
                        thread.participantDetails[otherUserId]
                            as Map<String, dynamic>?;
                    final name = otherUserDetails?['name'] ?? 'User';
                    final role = otherUserDetails?['role'] as String? ?? '';
                    final timeString = DateFormat.jm().format(
                      thread.updatedAt,
                    );

                    return Container(
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: context.colors.border.withValues(alpha: 0.5),
                          width: 0.5,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            context.push('/chat/${thread.id}');
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                // Squircle Avatar
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: context.colors.primarySurface,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    name.isNotEmpty
                                        ? name[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 18,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),

                                // Thread Details
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              name,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 15,
                                                letterSpacing: -0.2,
                                                color:
                                                    context.colors.textPrimary,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (role.isNotEmpty) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: role == 'rider'
                                                    ? Colors.amber.shade100
                                                    : role == 'seller'
                                                        ? AppColors.primaryLight
                                                            .withValues(
                                                                alpha: 0.3)
                                                        : Colors.blue.shade50,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                role.toUpperCase(),
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w700,
                                                  letterSpacing: 0.3,
                                                  color: role == 'rider'
                                                      ? Colors.amber.shade900
                                                      : role == 'seller'
                                                          ? AppColors
                                                              .primaryDark
                                                          : Colors
                                                              .blue.shade800,
                                                ),
                                              ),
                                            ),
                                          ],
                                          const SizedBox(width: 8),
                                          Text(
                                            timeString,
                                            style: TextStyle(
                                              color:
                                                  context.colors.textTertiary,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          if (thread.contextType ==
                                              'order_delivery') ...[
                                            const Icon(
                                              Icons.local_shipping_rounded,
                                              size: 14,
                                              color: Colors.amber,
                                            ),
                                            const SizedBox(width: 4),
                                          ] else if (thread.contextType ==
                                              'product_inquiry') ...[
                                            const Icon(
                                              Icons.shopping_bag_outlined,
                                              size: 14,
                                              color: AppColors.primary,
                                            ),
                                            const SizedBox(width: 4),
                                          ] else if (thread.contextType ==
                                              'shop_inquiry') ...[
                                            const Icon(
                                              Icons.storefront_outlined,
                                              size: 14,
                                              color: AppColors.primary,
                                            ),
                                            const SizedBox(width: 4),
                                          ],
                                          Expanded(
                                            child: Builder(
                                              builder: (context) {
                                                final sticker =
                                                    ChatStickerCatalog.fromMessageText(
                                                      thread.lastMessage,
                                                    );
                                                final previewText = thread
                                                        .lastMessage.isEmpty
                                                    ? 'Say hello!'
                                                    : sticker != null
                                                        ? '${sticker.emoji} ${sticker.title} • ${sticker.banglaSubtitle}'
                                                        : thread.lastMessage;
                                                return Text(
                                                  previewText,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: thread.lastMessage
                                                            .isEmpty
                                                        ? context
                                                            .colors.textTertiary
                                                        : context.colors
                                                            .textSecondary,
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  ],
                );
              },
              loading: () => ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.md),
                itemCount: 4,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, _) => const ChawaSkeleton(
                  width: double.infinity,
                  height: 74,
                  borderRadius: 16,
                ),
              ),
              error: (err, stack) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Text(
                    'Error: $err',
                    style: const TextStyle(color: AppColors.destructive),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
