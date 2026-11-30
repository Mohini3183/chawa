import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

bool get isRunningInFlutterTest => false;

/// Zero-cost native browser Web Speech API (`SpeechRecognition` / `webkitSpeechRecognition`)
/// supporting both Bangla (`bn-BD`) and English (`en-US`).
Future<String?> listenWebSpeech(String locale) async {
  final completer = Completer<String?>();
  try {
    final win = globalContext;
    final speechCtor = win.getProperty<JSAny?>('SpeechRecognition'.toJS) ??
        win.getProperty<JSAny?>('webkitSpeechRecognition'.toJS);
    if (speechCtor == null) {
      return null;
    }
    final recognition = (speechCtor as JSFunction).callAsConstructor<JSObject>();
    recognition.setProperty('lang'.toJS, locale.toJS);
    recognition.setProperty('interimResults'.toJS, false.toJS);
    recognition.setProperty('maxAlternatives'.toJS, 1.toJS);

    recognition.setProperty(
      'onresult'.toJS,
      ((JSObject event) {
        try {
          final results = event.getProperty<JSObject?>('results'.toJS);
          final firstResult = results?.getProperty<JSObject?>('0'.toJS);
          final firstAlt = firstResult?.getProperty<JSObject?>('0'.toJS);
          final transcript =
              firstAlt?.getProperty<JSString?>('transcript'.toJS)?.toDart;
          if (!completer.isCompleted) {
            completer.complete(transcript?.trim());
          }
        } catch (_) {
          if (!completer.isCompleted) completer.complete(null);
        }
      }).toJS,
    );

    recognition.setProperty(
      'onerror'.toJS,
      ((JSAny? _) {
        if (!completer.isCompleted) completer.complete(null);
      }).toJS,
    );

    recognition.setProperty(
      'onend'.toJS,
      ((JSAny? _) {
        if (!completer.isCompleted) completer.complete(null);
      }).toJS,
    );

    recognition.callMethod('start'.toJS);
  } catch (_) {
    if (!completer.isCompleted) completer.complete(null);
  }

  return completer.future.timeout(
    const Duration(seconds: 10),
    onTimeout: () => null,
  );
}

