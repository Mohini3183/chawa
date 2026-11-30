import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider controlling whether in-app sound effects are enabled.
final soundEnabledProvider =
    StateNotifierProvider<SoundEnabledNotifier, bool>((ref) {
  return SoundEnabledNotifier();
});

class SoundEnabledNotifier extends StateNotifier<bool> {
  static const _soundKey = 'app_sound_enabled';

  SoundEnabledNotifier() : super(true) {
    _loadPreference();
  }

  Future<void> _loadPreference() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(_soundKey);
    if (saved != null) {
      state = saved;
    }
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_soundKey, enabled);
    if (enabled) {
      await SoundService.playTap(null, true);
    }
  }

  Future<void> toggle() => setEnabled(!state);
}

/// Service for playing pleasant, user-gesture-bound sound & haptic effects.
/// Complies with browser autoplay policies and Firebase Spark zero-cost rules.
class SoundService {
  SoundService._();

  static bool _resolveEnabled(WidgetRef? ref, bool? enabled) {
    if (enabled != null) return enabled;
    if (ref != null) return ref.read(soundEnabledProvider);
    return true;
  }

  /// Subtle pop & haptic pulse when adding an item to the shopping bag.
  static Future<void> playAddToCart([WidgetRef? ref, bool? enabled]) async {
    HapticFeedback.mediumImpact();
    if (!_resolveEnabled(ref, enabled)) return;
    try {
      await SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }

  /// Celebratory cadence when an order is placed or a coupon is unlocked.
  static Future<void> playOrderSuccess([WidgetRef? ref, bool? enabled]) async {
    HapticFeedback.heavyImpact();
    if (!_resolveEnabled(ref, enabled)) return;
    try {
      await SystemSound.play(SystemSoundType.click);
      await Future<void>.delayed(const Duration(milliseconds: 90));
      HapticFeedback.lightImpact();
      await SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }

  /// Sparkle feedback when scratching and revealing a reward card.
  static Future<void> playScratchReveal([WidgetRef? ref, bool? enabled]) async {
    HapticFeedback.mediumImpact();
    if (!_resolveEnabled(ref, enabled)) return;
    try {
      await SystemSound.play(SystemSoundType.click);
      await Future<void>.delayed(const Duration(milliseconds: 70));
      HapticFeedback.selectionClick();
      await SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }

  /// Crisp click when sending a live chat sticker or message.
  static Future<void> playStickerSent([WidgetRef? ref, bool? enabled]) async {
    HapticFeedback.lightImpact();
    if (!_resolveEnabled(ref, enabled)) return;
    try {
      await SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }

  /// Gentle alert chime & haptic pulse when receiving or viewing unread notifications.
  static Future<void> playNotification([WidgetRef? ref, bool? enabled]) async {
    HapticFeedback.lightImpact();
    if (!_resolveEnabled(ref, enabled)) return;
    try {
      await SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }

  /// Standard micro-interaction tap sound.
  static Future<void> playTap([WidgetRef? ref, bool? enabled]) async {
    HapticFeedback.selectionClick();
    if (!_resolveEnabled(ref, enabled)) return;
    try {
      await SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }
}
