import 'dart:io' show Platform;

Future<String?> listenWebSpeech(String locale) async => null;

bool get isRunningInFlutterTest =>
    Platform.environment.containsKey('FLUTTER_TEST');
