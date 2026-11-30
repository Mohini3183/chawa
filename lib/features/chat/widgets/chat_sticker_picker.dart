import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/chawa_colors.dart';

class ChatStickerItem {
  final String id;
  final String emoji;
  final String title;
  final String banglaSubtitle;
  final List<Color> gradientColors;

  const ChatStickerItem({
    required this.id,
    required this.emoji,
    required this.title,
    required this.banglaSubtitle,
    required this.gradientColors,
  });

  String get token => '[sticker:$id]';
}

class ChatStickerCatalog {
  ChatStickerCatalog._();

  static const List<ChatStickerItem> stickers = [
    ChatStickerItem(
      id: 'fast_delivery',
      emoji: '🚀📦',
      title: 'Fast Delivery!',
      banglaSubtitle: 'দ্রুত ডেলিভারি',
      gradientColors: [Color(0xFF059669), Color(0xFF10B981)],
    ),
    ChatStickerItem(
      id: 'deal_done',
      emoji: '🤝✨',
      title: 'Deal Confirmed',
      banglaSubtitle: 'ডিল কনফার্মড',
      gradientColors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
    ),
    ChatStickerItem(
      id: 'thank_you',
      emoji: '🙏💚',
      title: 'Thank You!',
      banglaSubtitle: 'অসংখ্য ধন্যবাদ',
      gradientColors: [Color(0xFF7C3AED), Color(0xFF8B5CF6)],
    ),
    ChatStickerItem(
      id: 'in_stock',
      emoji: '✅🛍️',
      title: 'In Stock Ready',
      banglaSubtitle: 'স্টকে আছে',
      gradientColors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
    ),
    ChatStickerItem(
      id: 'discount_please',
      emoji: '🏷️🔥',
      title: 'Best Price Please?',
      banglaSubtitle: 'ডিসকাউন্ট হবে?',
      gradientColors: [Color(0xFFD97706), Color(0xFFF59E0B)],
    ),
    ChatStickerItem(
      id: 'on_the_way',
      emoji: '🛵💨',
      title: 'On The Way!',
      banglaSubtitle: 'রাইডার আসছে',
      gradientColors: [Color(0xFFEA580C), Color(0xFFF97316)],
    ),
    ChatStickerItem(
      id: 'cash_ready',
      emoji: '💵👌',
      title: 'Cash Ready',
      banglaSubtitle: 'ক্যাশ রেডি আছে',
      gradientColors: [Color(0xFF16A34A), Color(0xFF22C55E)],
    ),
    ChatStickerItem(
      id: 'five_stars',
      emoji: '⭐⭐⭐⭐⭐',
      title: '5-Star Service!',
      banglaSubtitle: 'দারুণ সার্ভিস',
      gradientColors: [Color(0xFFB45309), Color(0xFFEAB308)],
    ),
  ];

  static const List<String> quickEmojis = [
    '👍',
    '❤️',
    '🔥',
    '🎉',
    '🙏',
    '✨',
    '💯',
    '🚚',
    '📦',
    '💵',
    '⭐',
    '🤝',
    '😊',
    '🙌',
    '⚡',
    '🛍️',
  ];

  static ChatStickerItem? fromMessageText(String text) {
    final trimmed = text.trim();
    if (!trimmed.startsWith('[sticker:') || !trimmed.endsWith(']')) {
      return null;
    }
    final id = trimmed.substring(9, trimmed.length - 1);
    for (final s in stickers) {
      if (s.id == id) return s;
    }
    return null;
  }
}

/// Renders an illustrated sticker card inside a chat bubble when a message is a sticker token.
class ChatStickerBubble extends StatelessWidget {
  final ChatStickerItem sticker;

  const ChatStickerBubble({super.key, required this.sticker});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 2),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: sticker.gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: sticker.gradientColors.first.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            sticker.emoji,
            style: const TextStyle(fontSize: 32),
          ),
          const SizedBox(height: 6),
          Text(
            sticker.title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
            ),
          ),
          Text(
            sticker.banglaSubtitle,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet picker for Live Chat Stickers & Emojis (Feature #5).
class ChatStickerPickerSheet extends StatelessWidget {
  final ValueChanged<ChatStickerItem> onSelectSticker;
  final ValueChanged<String> onSelectEmoji;

  const ChatStickerPickerSheet({
    super.key,
    required this.onSelectSticker,
    required this.onSelectEmoji,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(
                    Icons.emoji_emotions_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Chawa Stickers & Emojis',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: context.colors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Quick Emoji Bar
              SizedBox(
                height: 46,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: ChatStickerCatalog.quickEmojis.length,
                  separatorBuilder: (context, index) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final emoji = ChatStickerCatalog.quickEmojis[index];
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onSelectEmoji(emoji),
                      child: Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: context.colors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 22),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'EXPRESSIVE SHOPPING STICKERS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: context.colors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: ChatStickerCatalog.stickers.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.15,
                ),
                itemBuilder: (context, index) {
                  final sticker = ChatStickerCatalog.stickers[index];
                  return InkWell(
                    key: Key('chat_sticker_${sticker.id}'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onSelectSticker(sticker),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: sticker.gradientColors,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Text(
                            sticker.emoji,
                            style: const TextStyle(fontSize: 22),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sticker.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  sticker.banglaSubtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.88),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

