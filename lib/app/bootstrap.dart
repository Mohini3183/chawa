import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:chawa/firebase_options.dart';
import '../core/services/fcm_service.dart';
import '../core/constants/app_constants.dart';

class Bootstrap {
  Bootstrap._();

  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;

    // Firebase
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    if (kReleaseMode) {
      // Removed workerBaseUrl and recaptchaSiteKey checks for deadline simplification
    }

    // App Check (Avoid activating with dummy recaptcha key on web to prevent 400 Bad Request spam)
    try {
      if (kIsWeb) {
        if (AppConstants.recaptchaSiteKey.isNotEmpty && AppConstants.recaptchaSiteKey != 'recaptcha-v3-site-key') {
          await FirebaseAppCheck.instance.activate(
            providerWeb: ReCaptchaV3Provider(AppConstants.recaptchaSiteKey),
          );
        }
      } else {
        await FirebaseAppCheck.instance.activate(
          providerAndroid: kDebugMode
              ? const AndroidDebugProvider()
              : const AndroidPlayIntegrityProvider(),
          providerApple: kDebugMode
              ? const AppleDebugProvider()
              : const AppleDeviceCheckProvider(),
        );
      }
    } catch (e) {
      if (kReleaseMode) {
        throw Exception('Failed to initialize App Check in release mode: $e');
      }
      debugPrint('Failed to initialize App Check: $e');
    }

    // System UI (may throw on web)
    try {
      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
        ),
      );
    } catch (e) {
      debugPrint('SystemUIOverlayStyle not supported: $e');
    }

    // Preferred orientations (may throw on web)
    try {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    } catch (e) {
      debugPrint('Preferred orientations not supported: $e');
    }

    // Initialize FCM (Best effort, do not block startup)
    FcmService.instance.init().catchError((e) {
      debugPrint(
        'FCM initialization failed (continuing without notifications): $e',
      );
    });

    _initialized = true;
  }
}
