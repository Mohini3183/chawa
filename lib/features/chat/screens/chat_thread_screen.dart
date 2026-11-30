import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/chawa_colors.dart';
import '../../../core/services/media_service.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/chawa_snackbar.dart';
import '../../../data/models/chat_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../core/services/sound_service.dart';
import '../providers/chat_providers.dart';
import '../widgets/chat_sticker_picker.dart';

/// C38: Interactive Real-time Chat Thread Screen
///
/// Features:
/// - Real-time bidirectional messaging following Apple HIG guidelines
/// - In-app image sharing with instant preview & full-screen lightbox
/// - Role-aware context headers (Customer ↔ Seller, Customer ↔ Rider)
/// - Interactive Product & Order context banners
/// - One-tap quick reply chips for rapid delivery & order coordination
/// - Direct phone call button for delivery coordination
class ChatThreadScreen extends ConsumerStatefulWidget {
  final String threadId;

  const ChatThreadScreen({super.key, required this.threadId});

  @override
  ConsumerState<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends ConsumerState<ChatThreadScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isUploadingImage = false;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage({String? overrideText}) async {
    final text = (overrideText ?? _messageController.text).trim();
    if (text.isEmpty) return;

    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) return;

    HapticFeedback.lightImpact();
    if (overrideText == null) {
      _messageController.clear();
    }

    final thread =
        ref.read(threadDetailsProvider(widget.threadId)).valueOrNull;
    final myDetails =
        thread?.participantDetails[user.uid] as Map<String, dynamic>?;
    final myRole = myDetails?['role'] as String? ?? 'customer';
    final myName =
        user.displayName ?? (myDetails?['name'] as String? ?? 'User');

    final repo = ref.read(chatRepositoryProvider);
    final result = await repo.sendMessage(
      widget.threadId,
      user.uid,
      text,
      senderName: myName,
      senderRole: myRole,
    );

    if (result.isFailure && mounted) {
      ChawaSnackbar.show(context, message: 'Failed to send: ${result.error}');
      if (overrideText == null) {
        _messageController.text = text;
      }
    }
  }

  Future<void> _pickAndSendImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: source,
      imageQuality: 75,
      maxWidth: 1200,
    );

    if (pickedFile == null) return;

    HapticFeedback.mediumImpact();
    setState(() => _isUploadingImage = true);

    try {
      final user = ref.read(authRepositoryProvider).currentUser;
      if (user == null) {
        throw Exception('User not signed in');
      }

      final bytes = await pickedFile.readAsBytes();
      final mediaService = ref.read(mediaServiceProvider);

      final uploadResult = await mediaService.uploadBytes(
        bytes,
        filename: pickedFile.name,
        folder: 'users/${user.uid}/chat',
        purpose: 'chat_attachment',
      );

      if (uploadResult.isFailure) {
        throw Exception(uploadResult.error);
      }

      final media = uploadResult.value!;
      final repo = ref.read(chatRepositoryProvider);

      final thread =
          ref.read(threadDetailsProvider(widget.threadId)).valueOrNull;
      final myDetails =
          thread?.participantDetails[user.uid] as Map<String, dynamic>?;
      final myRole = myDetails?['role'] as String? ?? 'customer';
      final myName =
          user.displayName ?? (myDetails?['name'] as String? ?? 'User');

      final sendResult = await repo.sendImageMessage(
        threadId: widget.threadId,
        senderId: user.uid,
        senderName: myName,
        senderRole: myRole,
        imageUrl: media.secureUrl,
      );

      if (sendResult.isFailure && mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Failed to send image: ${sendResult.error}',
        );
      }
    } catch (e) {
      if (mounted) {
        ChawaSnackbar.show(context, message: 'Error processing photo: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isUploadingImage = false);
      }
    }
  }

  void _showImageSourcePicker() {
    showCupertinoModalPopup(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Send Photo Attachment'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(ctx);
              _pickAndSendImage(ImageSource.camera);
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.photo_camera_rounded, size: 20),
                SizedBox(width: 8),
                Text('Take a Photo'),
              ],
            ),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(ctx);
              _pickAndSendImage(ImageSource.gallery);
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.photo_library_rounded, size: 20),
                SizedBox(width: 8),
                Text('Choose from Gallery'),
              ],
            ),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  void _openImageLightbox(String imageUrl) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          fit: StackFit.expand,
          children: [
            InteractiveViewer(
              minScale: 0.8,
              maxScale: 3.5,
              child: Center(
                child: AppImage(
                  imageUrl,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              top: 44,
              right: 16,
              child: CircleAvatar(
                backgroundColor: Colors.black54,
                child: IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _makePhoneCall(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri.parse('tel:$cleanPhone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Could not launch dialer for $phone',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final messagesState = ref.watch(chatMessagesProvider(widget.threadId));
    final threadState = ref.watch(threadDetailsProvider(widget.threadId));
    final currentUser = ref.watch(authRepositoryProvider).currentUser;

    final thread = threadState.valueOrNull;
    final otherName =
        thread?.getOtherParticipantName(currentUser?.uid) ?? 'Chat';
    final otherRole = thread?.getOtherParticipantRole(currentUser?.uid) ?? '';
    final otherPhone =
        thread?.getOtherParticipantPhone(currentUser?.uid) ?? '';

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
                context.go(RoutePaths.sellerChat);
              } else if (uriPath.startsWith('/rider')) {
                context.go(RoutePaths.riderChat);
              } else if (uriPath.startsWith('/admin')) {
                context.go(RoutePaths.adminDashboard);
              } else {
                context.go(RoutePaths.customerChat);
              }
            }
          },
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: context.colors.primarySurface,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(
                otherName.isNotEmpty ? otherName[0].toUpperCase() : '?',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    otherName,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: context.colors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (otherRole.isNotEmpty)
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: otherRole == 'rider'
                                ? Colors.amber.shade100
                                : otherRole == 'seller'
                                    ? AppColors.primaryLight
                                        .withValues(alpha: 0.3)
                                    : Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            otherRole.toUpperCase(),
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                              color: otherRole == 'rider'
                                  ? Colors.amber.shade900
                                  : otherRole == 'seller'
                                      ? AppColors.primaryDark
                                      : Colors.blue.shade800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Online',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF34C759),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (otherPhone.isNotEmpty)
            IconButton(
              icon: const Icon(
                Icons.phone_rounded,
                color: AppColors.primary,
                size: 22,
              ),
              tooltip: 'Call $otherName',
              onPressed: () {
                HapticFeedback.selectionClick();
                _makePhoneCall(otherPhone);
              },
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              children: [
                // Context Header Banner (Order Delivery or Product Inquiry)
                if (thread != null && thread.contextMetadata != null)
                  _buildContextBanner(thread),

                // Message Stream List
                Expanded(
                  child: messagesState.when(
                    data: (messages) {
                      if (messages.isEmpty) {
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
                                  Icons.chat_bubble_outline_rounded,
                                  size: 28,
                                  color: context.colors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No messages yet.',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.3,
                                  color: context.colors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Say hello or use the quick replies below!',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: context.colors.textTertiary,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return ListView.builder(
                        controller: _scrollController,
                        reverse: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final message = messages[index];
                          final isMe = message.senderId == currentUser?.uid;

                          return _buildMessageItem(message, isMe);
                        },
                      );
                    },
                    loading: () => const Center(
                      child: CupertinoActivityIndicator(radius: 14),
                    ),
                    error: (err, stack) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Text(
                          'Error loading chat: $err',
                          style:
                              const TextStyle(color: AppColors.destructive),
                        ),
                      ),
                    ),
                  ),
                ),

                // Uploading photo preview bar
                if (_isUploadingImage)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    color: context.colors.primarySurface,
                    child: const Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CupertinoActivityIndicator(radius: 8),
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Compressing & sending photo...',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                // Quick Action / Suggestion Chips
                _buildQuickActionChips(thread?.contextType ?? 'general'),

                // Input Bar with Attachment Button
                _buildInputBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContextBanner(ChatThreadModel thread) {
    final meta = thread.contextMetadata!;
    final isOrder = thread.contextType == 'order_delivery';

    if (isOrder) {
      final orderNumber = meta['orderNumber'] ?? meta['orderId'] ?? 'Order';
      final status = meta['status'] ?? 'Active';
      final total = meta['total'] != null ? '৳${meta['total']}' : '';

      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: context.colors.border.withValues(alpha: 0.5),
            width: 0.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.local_shipping_rounded,
                color: Colors.amber,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Delivery for #$orderNumber',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      letterSpacing: -0.2,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          status.toString().toUpperCase(),
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                      if (total.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Text(
                          total,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                final orderId = thread.contextId ?? meta['orderId'];
                if (orderId != null) {
                  final roleName =
                      ref.read(userProfileProvider).valueOrNull?.role.name;
                  if (roleName == 'seller') {
                    context.push(RoutePaths.sellerOrders);
                  } else if (roleName == 'rider') {
                    context.push(
                      RoutePaths.riderDeliveryDetails.replaceFirst(
                        ':orderId',
                        orderId.toString(),
                      ),
                    );
                  } else {
                    context.push(
                      RoutePaths.customerOrderTracking
                          .replaceFirst(':id', orderId.toString()),
                    );
                  }
                }
              },
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: const Text('View Order', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
      );
    } else if (thread.contextType == 'shop_inquiry') {
      final shopName = meta['shopName'] ?? meta['name'] ?? 'Shop';
      final logoUrl = meta['logoUrl'] as String?;
      final rating = meta['rating'] != null ? meta['rating'].toString() : '';
      final followers =
          meta['followers'] != null ? '${meta['followers']} followers' : '';
      final shopId = thread.contextId ?? meta['shopId'];

      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: context.colors.border.withValues(alpha: 0.5),
            width: 0.5,
          ),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: (logoUrl != null && logoUrl.isNotEmpty)
                  ? AppImage(
                      logoUrl,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      width: 44,
                      height: 44,
                      color: context.colors.primarySurface,
                      child: const Icon(
                        Icons.storefront_rounded,
                        color: AppColors.primary,
                        size: 24,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          shopName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: context.colors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.verified_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (rating.isNotEmpty) '⭐ $rating',
                      if (followers.isNotEmpty) followers,
                    ].join(' · '),
                    style: TextStyle(
                      color: context.colors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            if (shopId != null)
              TextButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  context.push(RoutePaths.shopProfile(shopId.toString()));
                },
                style:
                    TextButton.styleFrom(visualDensity: VisualDensity.compact),
                child:
                    const Text('Visit Shop', style: TextStyle(fontSize: 12)),
              ),
          ],
        ),
      );
    } else {
      final title = meta['title'] ?? 'Product';
      final price = meta['price'] != null ? '৳${meta['price']}' : '';
      final imageUrl = meta['imageUrl'] as String?;

      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: context.colors.border.withValues(alpha: 0.5),
            width: 0.5,
          ),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AppImage(
                imageUrl,
                width: 44,
                height: 44,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: context.colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    price,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                final prodId = thread.contextId ?? meta['productId'];
                if (prodId != null) {
                  context.push(RoutePaths.productDetails(prodId));
                }
              },
              style:
                  TextButton.styleFrom(visualDensity: VisualDensity.compact),
              child:
                  const Text('View Product', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildQuickActionChips(String contextType) {
    final List<String> suggestions = contextType == 'order_delivery'
        ? [
            '📍 I\'m downstairs',
            '🚪 Leave at door',
            '⏱️ What\'s your ETA?',
            '📞 Call on arrival',
            '💵 Cash is ready',
          ]
        : contextType == 'shop_inquiry'
            ? [
                '📦 Is this in stock?',
                '🚚 Do you offer home delivery?',
                '📍 What is your shop location?',
                '📸 Can I see actual photos?',
                '🏷️ Any discount on bulk order?',
              ]
            : [
                '📦 Is this in stock?',
                '🚚 When will it ship?',
                '📸 Can I see actual photos?',
                '🏷️ Any discount on 2+ items?',
              ];

    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: suggestions.length,
        separatorBuilder: (_, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final text = suggestions[index];
          return ActionChip(
            label: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                color: context.colors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
            backgroundColor: context.colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: context.colors.border.withValues(alpha: 0.5),
                width: 0.5,
              ),
            ),
            onPressed: () => _sendMessage(overrideText: text),
          );
        },
      ),
    );
  }

  Widget _buildMessageItem(ChatMessageModel message, bool isMe) {
    final timeStr = DateFormat.jm().format(message.createdAt);
    final sticker = ChatStickerCatalog.fromMessageText(message.text);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: isMe ? AppColors.primary : context.colors.surface,
          borderRadius: BorderRadius.circular(18).copyWith(
            bottomRight:
                isMe ? const Radius.circular(4) : const Radius.circular(18),
            bottomLeft:
                !isMe ? const Radius.circular(4) : const Radius.circular(18),
          ),
          border: isMe
              ? null
              : Border.all(
                  color: context.colors.border.withValues(alpha: 0.5),
                  width: 0.5,
                ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18).copyWith(
            bottomRight:
                isMe ? const Radius.circular(4) : const Radius.circular(18),
            bottomLeft:
                !isMe ? const Radius.circular(4) : const Radius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Image Content
              if (message.isImage && message.imageUrl != null)
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _openImageLightbox(message.imageUrl!);
                  },
                  child: Stack(
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxHeight: 240,
                          minWidth: 160,
                        ),
                        child: AppImage(
                          message.imageUrl!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                        ),
                      ),
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.zoom_in_rounded,
                                color: Colors.white,
                                size: 12,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Tap to view',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // 2. Product Card in Message
              if (message.isProduct && message.productMetadata != null)
                _buildProductMessageCard(message.productMetadata!, isMe),

              // 3. Order Card in Message
              if (message.isOrder && message.orderMetadata != null)
                _buildOrderMessageCard(message.orderMetadata!, isMe),

              // 3b. Expressive Sticker Card in Message
              if (sticker != null) ChatStickerBubble(sticker: sticker),

              // 4. Text and Timestamp
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (sticker == null &&
                        message.text.isNotEmpty &&
                        (!message.isImage || message.text != '📷 Photo'))
                      Text(
                        message.text,
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.35,
                          color:
                              isMe ? Colors.white : context.colors.textPrimary,
                        ),
                      ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          timeStr,
                          style: TextStyle(
                            fontSize: 10,
                            color: isMe
                                ? Colors.white.withValues(alpha: 0.75)
                                : context.colors.textTertiary,
                          ),
                        ),
                        if (isMe) ...[
                          const SizedBox(width: 4),
                          Icon(
                            Icons.done_all_rounded,
                            size: 13,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductMessageCard(Map<String, dynamic> prod, bool isMe) {
    final title = prod['title'] ?? 'Product';
    final price = prod['price'] != null ? '৳${prod['price']}' : '';
    final imageUrl = prod['imageUrl'] as String?;

    return Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isMe
            ? Colors.white.withValues(alpha: 0.15)
            : context.colors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isMe
              ? Colors.white24
              : context.colors.border.withValues(alpha: 0.5),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: AppImage(
              imageUrl,
              width: 40,
              height: 40,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: isMe ? Colors.white : context.colors.textPrimary,
                  ),
                ),
                Text(
                  price,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: isMe ? Colors.amber.shade200 : AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderMessageCard(Map<String, dynamic> ord, bool isMe) {
    final orderNumber = ord['orderNumber'] ?? ord['orderId'] ?? 'Order';
    final status = ord['status'] ?? 'Active';

    return Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isMe
            ? Colors.white.withValues(alpha: 0.15)
            : context.colors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isMe
              ? Colors.white24
              : context.colors.border.withValues(alpha: 0.5),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.inventory_2_outlined, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Order #$orderNumber • $status',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: isMe ? Colors.white : context.colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(
          top: BorderSide(
            color: context.colors.border.withValues(alpha: 0.5),
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Photo Attachment Button
            IconButton(
              icon: const Icon(
                Icons.add_photo_alternate_rounded,
                color: AppColors.primary,
                size: 24,
              ),
              tooltip: 'Attach Photo',
              onPressed: () {
                HapticFeedback.selectionClick();
                _showImageSourcePicker();
              },
            ),

            // Sticker & Emoji Picker Button (Feature #5)
            IconButton(
              icon: const Icon(
                Icons.emoji_emotions_outlined,
                color: AppColors.primary,
                size: 24,
              ),
              tooltip: 'Stickers & Emojis',
              onPressed: () {
                SoundService.playTap(ref);
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (sheetCtx) => ChatStickerPickerSheet(
                    onSelectSticker: (sticker) {
                      Navigator.pop(sheetCtx);
                      SoundService.playStickerSent(ref);
                      _sendMessage(overrideText: sticker.token);
                    },
                    onSelectEmoji: (emoji) {
                      Navigator.pop(sheetCtx);
                      SoundService.playTap(ref);
                      _messageController.text =
                          '${_messageController.text}$emoji';
                      _messageController.selection = TextSelection.fromPosition(
                        TextPosition(offset: _messageController.text.length),
                      );
                    },
                  ),
                );
              },
            ),

            // Message Text Input
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: context.colors.surfaceVariant
                      .withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: context.colors.border.withValues(alpha: 0.4),
                    width: 0.5,
                  ),
                ),
                child: TextField(
                  controller: _messageController,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'iMessage or chat...',
                    hintStyle: TextStyle(
                      color: context.colors.textTertiary,
                      fontSize: 14,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 9,
                    ),
                  ),
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Send Button
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primary,
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.arrow_upward_rounded,
                    color: Colors.white, size: 20),
                onPressed: () => _sendMessage(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
