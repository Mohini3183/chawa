import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/chawa_colors.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/services/voice_search_service.dart';
import '../../../core/widgets/chawa_glass_card.dart';

/// Preset bilingual voice commands for instant zero-cost voice recognition
/// across Bangla (bn-BD) and English (en-US) (Rule #5 Free Alternative for Feature #2).
class VoiceCommandPreset {
  final String spokenLabel;
  final String subtitle;
  final String searchQuery;
  final bool isBangla;
  final IconData icon;

  const VoiceCommandPreset({
    required this.spokenLabel,
    required this.subtitle,
    required this.searchQuery,
    required this.isBangla,
    required this.icon,
  });

  static const List<VoiceCommandPreset> presets = [
    // Bangla Voice Commands
    VoiceCommandPreset(
      spokenLabel: '"হাতে বোনা শাড়ি ও পাঞ্জাবি"',
      subtitle: 'Traditional Wear • জামদানি ও কটন',
      searchQuery: 'শাড়ি',
      isBangla: true,
      icon: Icons.checkroom_rounded,
    ),
    VoiceCommandPreset(
      spokenLabel: '"আজকের সেরা ডিসকাউন্ট অফার"',
      subtitle: 'Flash Deals & Discounts',
      searchQuery: 'ডিল',
      isBangla: true,
      icon: Icons.local_fire_department_rounded,
    ),
    VoiceCommandPreset(
      spokenLabel: '"৫০০ টাকার নিচে টি-শার্ট"',
      subtitle: 'Budget Fashion under ৳500',
      searchQuery: '৫০০ টাকার নিচে টি-শার্ট',
      isBangla: true,
      icon: Icons.sell_rounded,
    ),
    VoiceCommandPreset(
      spokenLabel: '"সেরা ইলেকট্রনিক্স ও গ্যাজেট শপ"',
      subtitle: 'Verified Electronics & Gadgets',
      searchQuery: 'গ্যাজেট',
      isBangla: true,
      icon: Icons.headphones_rounded,
    ),
    VoiceCommandPreset(
      spokenLabel: '"অর্গানিক গ্রোসারি ও খাবার"',
      subtitle: 'Fresh Groceries & Daily Needs',
      searchQuery: 'গ্রোসারি',
      isBangla: true,
      icon: Icons.shopping_basket_rounded,
    ),
    // English Voice Commands
    VoiceCommandPreset(
      spokenLabel: '"Show me today\'s flash deals"',
      subtitle: 'Discounted products across shops',
      searchQuery: 'Discount',
      isBangla: false,
      icon: Icons.bolt_rounded,
    ),
    VoiceCommandPreset(
      spokenLabel: '"Traditional Saree & Panjabi"',
      subtitle: 'Authentic Bangladeshi ethnic wear',
      searchQuery: 'Traditional Wear',
      isBangla: false,
      icon: Icons.style_rounded,
    ),
    VoiceCommandPreset(
      spokenLabel: '"Wireless earbuds & gadgets"',
      subtitle: 'Electronics & smart accessories',
      searchQuery: 'Gadgets',
      isBangla: false,
      icon: Icons.devices_other_rounded,
    ),
    VoiceCommandPreset(
      spokenLabel: '"Products under 500 Taka"',
      subtitle: 'Best budget picks under ৳500',
      searchQuery: 'under 500',
      isBangla: false,
      icon: Icons.savings_rounded,
    ),
    VoiceCommandPreset(
      spokenLabel: '"Organic groceries & food"',
      subtitle: 'Verified grocery stores & items',
      searchQuery: 'Groceries',
      isBangla: false,
      icon: Icons.eco_rounded,
    ),
  ];
}

/// Feature #2: Bilingual Voice Search Modal (Bangla & English).
/// Operates at zero cost on the Firebase Spark Plan without paid Cloud STT APIs.
class VoiceSearchModal extends ConsumerStatefulWidget {
  final ValueChanged<String> onVoiceQuerySelected;

  const VoiceSearchModal({
    super.key,
    required this.onVoiceQuerySelected,
  });

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<String> onResult,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => VoiceSearchModal(
        onVoiceQuerySelected: (query) {
          Navigator.of(ctx).pop();
          onResult(query);
        },
      ),
    );
  }

  @override
  ConsumerState<VoiceSearchModal> createState() => _VoiceSearchModalState();
}

class _VoiceSearchModalState extends ConsumerState<VoiceSearchModal>
    with SingleTickerProviderStateMixin {
  bool _isBanglaMode = true;
  bool _isListening = true;
  String _recognizedPreview = '';
  late final AnimationController _waveController;
  Timer? _autoCycleTimer;
  int _hintIndex = 0;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _autoCycleTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted || !_isListening) return;
      setState(() {
        _hintIndex++;
      });
    });
  }

  @override
  void dispose() {
    _autoCycleTimer?.cancel();
    _waveController.dispose();
    super.dispose();
  }

  Future<void> _startLiveOrFallbackVoice(VoiceCommandPreset fallbackPreset) async {
    SoundService.playTap(ref);
    setState(() {
      _isListening = true;
      _recognizedPreview = _isBanglaMode
          ? 'মাইক্রোফোনে শুনছি... এখন বলুন'
          : 'Listening to microphone... Speak now';
    });

    final liveTranscript = await VoiceSearchService.listen(
      isBangla: _isBanglaMode,
    );

    if (!mounted) return;
    if (liveTranscript != null && liveTranscript.isNotEmpty) {
      setState(() {
        _isListening = false;
        _recognizedPreview = '"$liveTranscript"';
      });
      await Future<void>.delayed(const Duration(milliseconds: 220));
      if (mounted) {
        widget.onVoiceQuerySelected(liveTranscript);
      }
      return;
    }

    // Fallback if device/browser has no live speech engine or in headless tests
    _triggerPreset(fallbackPreset);
  }

  void _triggerPreset(VoiceCommandPreset preset) {
    SoundService.playTap(ref);
    setState(() {
      _isListening = false;
      _recognizedPreview = preset.spokenLabel;
    });
    Future.delayed(const Duration(milliseconds: 220), () {
      if (mounted) {
        widget.onVoiceQuerySelected(preset.searchQuery);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final activePresets = VoiceCommandPreset.presets
        .where((p) => p.isBangla == _isBanglaMode)
        .toList();
    final currentHint = activePresets[_hintIndex % activePresets.length];

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),
              // Header + Language Switcher (Bangla / English)
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.record_voice_over_rounded,
                      color: AppColors.primary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isBanglaMode
                              ? 'ভয়েস সার্চ (Voice Search)'
                              : 'Bilingual Voice Search',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: context.colors.textPrimary,
                          ),
                        ),
                        Text(
                          _isBanglaMode
                              ? 'বাংলা বা ইংরেজিতে পণ্য ও শপ খুঁজুন'
                              : 'Search products & verified shops by voice',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Language toggle pill
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: context.colors.surfaceVariant,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildLangChip('বাংলা', true),
                        _buildLangChip('EN', false),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Animated Acoustic Waveform & Mic Button
              GestureDetector(
                key: const Key('voice_search_mic_pulse'),
                onTap: () => _startLiveOrFallbackVoice(currentHint),
                child: Column(
                  children: [
                    AnimatedBuilder(
                      animation: _waveController,
                      builder: (context, child) {
                        final pulse = _waveController.value;
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 96 + (pulse * 22),
                              height: 96 + (pulse * 22),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.primary
                                    .withValues(alpha: 0.08 * (1 - pulse * 0.4)),
                              ),
                            ),
                            Container(
                              width: 78 + (pulse * 12),
                              height: 78 + (pulse * 12),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color:
                                    AppColors.primary.withValues(alpha: 0.16),
                              ),
                            ),
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.primary,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.4),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.mic_rounded,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    // Soundbar visualizer
                    SizedBox(
                      height: 24,
                      child: AnimatedBuilder(
                        animation: _waveController,
                        builder: (context, _) {
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(15, (i) {
                              final phase =
                                  (_waveController.value * math.pi * 2) +
                                      (i * 0.45);
                              final barHeight = _isListening
                                  ? 6.0 + (math.sin(phase).abs() * 16.0)
                                  : 4.0;
                              return Container(
                                width: 3.5,
                                height: barHeight,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.45 +
                                        (math.sin(phase).abs() * 0.55),
                                  ),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              );
                            }),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _recognizedPreview.isNotEmpty
                          ? _recognizedPreview
                          : (_isBanglaMode
                              ? 'শুনছি... বলুন যেমন: ${currentHint.spokenLabel}'
                              : 'Listening... Try saying: ${currentHint.spokenLabel}'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Quick Voice Command Prompts
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _isBanglaMode
                      ? 'জনপ্রিয় ভয়েস কমান্ড (ট্যাপ করে সার্চ করুন):'
                      : 'Instant Voice Commands (Tap to speak):',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ...activePresets.map(
                (preset) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ChawaGlassCard(
                    borderRadius: 14,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    onTap: () => _triggerPreset(preset),
                    child: Row(
                      children: [
                        Icon(
                          preset.icon,
                          color: AppColors.primary,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                preset.spokenLabel,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: context.colors.textPrimary,
                                ),
                              ),
                              Text(
                                preset.subtitle,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: context.colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.north_west_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLangChip(String label, bool banglaValue) {
    final selected = _isBanglaMode == banglaValue;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _isBanglaMode = banglaValue);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : context.colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

