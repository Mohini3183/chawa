import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'voice_search_stub.dart'
    if (dart.library.js_interop) 'voice_search_web.dart';

/// Zero-cost native Speech-to-Text service supporting Bangla (`bn-BD`) and English (`en-US`).
/// - On Web: Uses the browser's built-in Web Speech API (`SpeechRecognition` / `webkitSpeechRecognition`).
/// - On Android: Uses Android's built-in `RecognizerIntent.ACTION_RECOGNIZE_SPEECH` via MethodChannel.
class VoiceSearchService {
  static const MethodChannel _channel =
      MethodChannel('com.chawa.app/voice_search');

  /// Listens for a spoken search query in [isBangla] (`bn-BD` or `en-US`).
  /// Returns the recognized transcript, or `null` if unavailable/cancelled.
  static Future<String?> listen({required bool isBangla}) async {
    final locale = isBangla ? 'bn-BD' : 'en-US';
    final prompt = isBangla
        ? 'বলুন, আপনি কী খুঁজছেন? (যেমন: শাড়ি, পাঞ্জাবি, গ্যাজেট)'
        : 'Speak to search products or verified shops...';

    if (kIsWeb) {
      return listenWebSpeech(locale);
    }

    if (isRunningInFlutterTest) {
      return null;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final result = await _channel.invokeMethod<String>(
          'startVoiceSearch',
          {
            'locale': locale,
            'prompt': prompt,
          },
        );
        final trimmed = result?.trim();
        return (trimmed != null && trimmed.isNotEmpty) ? trimmed : null;
      } catch (_) {
        return null;
      }
    }

    return null;
  }
}

