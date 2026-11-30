import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/chawa_snackbar.dart';
import '../../../data/models/ai_chat_message.dart';
import '../../../data/models/product_model.dart';
import '../../../data/services/ai_search_service.dart';
import '../providers/cart_providers.dart';
import '../widgets/ai_chat_bubble.dart';
import '../widgets/ai_typing_indicator.dart';
import 'package:chawa/app/theme/chawa_colors.dart';
import '../../../core/widgets/chawa_ambient_background.dart';
import '../../../app/theme/app_gradients.dart';

/// Chawa AI Search & Shopping Concierge Screen (Apple HIG)
class AiSearchScreen extends ConsumerStatefulWidget {
  final bool embedded;
  final String? initialQuery;

  const AiSearchScreen({
    super.key,
    this.embedded = false,
    this.initialQuery,
  });

  @override
  ConsumerState<AiSearchScreen> createState() => _AiSearchScreenState();
}

class _AiSearchScreenState extends ConsumerState<AiSearchScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<AiChatMessage> _messages = [];
  List<AiChatSession> _sessions = [];
  String? _activeSessionId;

  bool _isLoading = false;
  bool _isInit = false;

  static const List<String> _starterPrompts = [
    '✨ Eid Panjabi under ৳2500',
    '🎧 Wireless Earbuds with ANC',
    '💄 Skincare Serums & Beauty',
    '📱 Best 5G Smartphones',
    '🍯 Pure Sundarban Honey',
    '👟 Casual Running Sneakers',
  ];

  @override
  void initState() {
    super.initState();
    _initChat();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  AiChatMessage _getGreeting() {
    return AiChatMessage(
      id: 'greeting',
      role: AiChatRole.assistant,
      text:
          "Hello! I am Chawa AI, your personal shopping assistant ✨\n\nTell me what you are looking for, your budget, or specific styles (e.g. \"পাঞ্জাবি ২৫০০ টাকার মধ্যে\" or \"Best wireless earbuds\"), and I'll find the best matching products from our verified stores!",
      suggestedFollowUps: _starterPrompts,
    );
  }

  Future<void> _initChat() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final aiService = ref.read(aiSearchServiceProvider);

    _sessions = await aiService.loadSessions(uid);
    if (_sessions.isNotEmpty) {
      _activeSessionId = _sessions.first.id;
      final storedMessages =
          await aiService.loadMessages(uid, _activeSessionId!);
      if (storedMessages.isNotEmpty) {
        _messages.addAll(storedMessages);
      } else {
        _messages.add(_getGreeting());
      }
    } else {
      _startNewSession();
    }

    if (mounted) {
      setState(() => _isInit = true);
    }

    // Auto-send initial query if provided from external search bar
    if (widget.initialQuery != null && widget.initialQuery!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _sendMessage(widget.initialQuery!.trim());
      });
    }
  }

  void _startNewSession() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final aiService = ref.read(aiSearchServiceProvider);
    final newId = DateTime.now().millisecondsSinceEpoch.toString();

    _activeSessionId = newId;
    _messages.clear();
    _messages.add(_getGreeting());

    final newSession = AiChatSession(
      id: newId,
      title: 'New Inquiry',
    );
    _sessions.insert(0, newSession);
    aiService.saveSessions(uid, _sessions);
    aiService.saveMessages(uid, newId, _messages);

    if (mounted) setState(() {});
  }

  Future<void> _switchSession(String sessionId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final aiService = ref.read(aiSearchServiceProvider);

    _activeSessionId = sessionId;
    _messages.clear();
    final stored = await aiService.loadMessages(uid, sessionId);
    if (stored.isNotEmpty) {
      _messages.addAll(stored);
    } else {
      _messages.add(_getGreeting());
    }
    if (mounted) setState(() {});
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage([String? textOverride]) async {
    final text = textOverride ?? _inputController.text.trim();
    if (text.isEmpty || _isLoading) return;

    HapticFeedback.lightImpact();
    if (textOverride == null) {
      _inputController.clear();
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    final aiService = ref.read(aiSearchServiceProvider);

    final userMsg = AiChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: AiChatRole.user,
      text: text,
    );

    setState(() {
      _messages.add(userMsg);
      _isLoading = true;
    });
    _scrollToBottom();

    // Auto-title session based on first user prompt
    if (_activeSessionId != null) {
      final sessionIndex =
          _sessions.indexWhere((s) => s.id == _activeSessionId);
      if (sessionIndex != -1 &&
          (_sessions[sessionIndex].title == 'New Inquiry' ||
              _messages.length <= 3)) {
        _sessions[sessionIndex].title =
            text.length > 26 ? '${text.substring(0, 26)}...' : text;
        _sessions[sessionIndex].updatedAt = DateTime.now();
        aiService.saveSessions(uid, _sessions);
      }
    }

    final reply = await aiService.sendMessage(
      userMessage: text,
      history: _messages,
    );

    if (mounted) {
      setState(() {
        _messages.add(reply);
        _isLoading = false;
      });
      _scrollToBottom();

      if (_activeSessionId != null) {
        aiService.saveMessages(uid, _activeSessionId!, _messages);
      }
    }
  }

  void _handleAddToCart(ProductModel product) async {
    HapticFeedback.mediumImpact();
    try {
      await ref.read(cartProvider.notifier).addItem(product);
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: '${product.name} added to your Bag!',
          type: SnackbarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        ChawaSnackbar.show(
          context,
          message: 'Could not add to bag: $e',
          type: SnackbarType.warning,
        );
      }
    }
  }

  void _showSessionsSheet() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final aiService = ref.read(aiSearchServiceProvider);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
            child: Container(
              color: context.colors.surface.withValues(alpha: 0.95),
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'AI Chat History',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                              color: context.colors.textPrimary,
                            ),
                          ),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                            ),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text(
                              'New Chat',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              _startNewSession();
                            },
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 16),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height * 0.45,
                      ),
                      child: _sessions.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Text(
                                'No previous chat sessions.',
                                style: TextStyle(
                                  color: context.colors.textSecondary,
                                ),
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: _sessions.length,
                              itemBuilder: (context, i) {
                                final session = _sessions[i];
                                final isSelected =
                                    session.id == _activeSessionId;

                                return ListTile(
                                  leading: Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    color: isSelected
                                        ? AppColors.primary
                                        : context.colors.textTertiary,
                                    size: 20,
                                  ),
                                  title: Text(
                                    session.title,
                                    style: TextStyle(
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? AppColors.primary
                                          : context.colors.textPrimary,
                                      fontSize: 14,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: IconButton(
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: context.colors.textTertiary,
                                    ),
                                    onPressed: () async {
                                      await aiService.deleteSession(
                                        uid,
                                        session.id,
                                      );
                                      setState(() {
                                        _sessions.removeWhere(
                                            (s) => s.id == session.id);
                                        if (_activeSessionId == session.id) {
                                          _startNewSession();
                                        }
                                      });
                                      if (ctx.mounted) Navigator.pop(ctx);
                                    },
                                  ),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    _switchSession(session.id);
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInit) {
      return const Center(child: CupertinoActivityIndicator(radius: 12));
    }

    Widget content = Column(
      children: [
        // Sub-header controls (History & Clear)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Llama 3 Intelligent Catalog Search',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                  color: context.colors.textTertiary,
                ),
              ),
              Row(
                children: [
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 32),
                      foregroundColor: context.colors.textSecondary,
                    ),
                    icon: const Icon(Icons.history_rounded, size: 16),
                    label: const Text(
                      'History',
                      style: TextStyle(fontSize: 12),
                    ),
                    onPressed: _showSessionsSheet,
                  ),
                  const SizedBox(width: 4),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 32),
                      foregroundColor: context.colors.textSecondary,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text(
                      'New',
                      style: TextStyle(fontSize: 12),
                    ),
                    onPressed: _startNewSession,
                  ),
                ],
              ),
            ],
          ),
        ),

        // Chat message list
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: _messages.length + (_isLoading ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == _messages.length) {
                return const AiTypingIndicator();
              }
              final msg = _messages[index];
              if (msg.role == AiChatRole.user) {
                return AiUserBubble(text: msg.text);
              } else {
                return AiAssistantBubble(
                  message: msg,
                  onFollowUpTap: (followUp) => _sendMessage(followUp),
                  onAddToCart: _handleAddToCart,
                  onProductTap: (product) {
                    context.push(RoutePaths.productDetails(product.id));
                  },
                );
              }
            },
          ),
        ),

        // Apple Translucent Floating Input Bar
        ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              padding: EdgeInsets.only(
                left: 14,
                right: 14,
                top: 10,
                bottom: widget.embedded
                    ? 12
                    : (MediaQuery.of(context).padding.bottom + 12),
              ),
              decoration: BoxDecoration(
                color: context.colors.surface.withValues(alpha: 0.88),
                border: Border(
                  top: BorderSide(
                    color: context.colors.border.withValues(alpha: 0.35),
                    width: 0.5,
                  ),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: context.colors.inputFill,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: context.isDarkMode
                              ? Colors.white.withValues(alpha: 0.12)
                              : context.colors.border.withValues(alpha: 0.6),
                          width: 0.6,
                        ),
                      ),
                      child: TextField(
                        controller: _inputController,
                        maxLines: 4,
                        minLines: 1,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        style: TextStyle(
                          fontSize: 14,
                          color: context.colors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Ask Chawa AI in English or বাংলা...',
                          hintStyle: TextStyle(
                            fontSize: 14,
                            color: context.colors.textTertiary,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 11,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: AppGradients.emeraldButton,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: _isLoading
                          ? const CupertinoActivityIndicator(
                              color: Colors.white,
                              radius: 8,
                            )
                          : const Icon(
                              Icons.arrow_upward_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                      onPressed: _isLoading ? null : () => _sendMessage(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );

    final responsiveContent = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: content,
      ),
    );

    if (widget.embedded) {
      return responsiveContent;
    }

    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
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
              context.go(RoutePaths.customerHome);
            }
          },
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                size: 16,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Chawa AI Shopping Assistant',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: context.colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
      body: ChawaAmbientBackground(
        type: ChawaAmbientType.indigo,
        child: SafeArea(top: true, bottom: false, child: responsiveContent),
      ),
    );
  }
}
