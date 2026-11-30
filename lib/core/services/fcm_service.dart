import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../firebase_options.dart';
import '../constants/firestore_paths.dart';

/// Top-level background message handler for FCM.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Initialize Firebase for background execution with current platform options
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  debugPrint('FCM Background message received: ${message.messageId}');
}

/// Service to handle Firebase Cloud Messaging (FCM) registration and routing.
class FcmService {
  FcmService._();

  static final FcmService instance = FcmService._();
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  /// Initialize FCM, request permissions, and set up message handlers.
  Future<void> init() async {
    if (_initialized) return;

    // 1. Request permissions (iOS primarily, but good practice everywhere)
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus != AuthorizationStatus.authorized) {
      debugPrint('FCM permission denied or provisional.');
      return;
    }

    // 2. Initialize local notifications for foreground display (Mobile only)
    if (!kIsWeb) {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings();
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      );

      await _localNotifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: _onLocalNotificationTapped,
      );

      // 3. Set background message handler (Mobile only)
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    }

    // 4. Handle foreground messages
    FirebaseMessaging.onMessage.listen(_onForegroundMessage);

    // 5. Handle messages that opened the app from background/terminated state
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpenedApp);

    // Check if the app was opened via a notification from a terminated state
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _onMessageOpenedApp(initialMessage);
    }

    // 6. Register token if a user is currently logged in
    _messaging.onTokenRefresh.listen(_saveTokenToFirestore);
    await _registerToken();

    // Sync FCM token on Auth state change (R2-016)
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        _registerToken();
      }
    });

    _initialized = true;
  }

  Future<void> _registerToken() async {
    try {
      final token = await _messaging.getToken();
      if (token != null) {
        await _saveTokenToFirestore(token);
      }
    } catch (e) {
      debugPrint('Failed to get FCM token: $e');
    }
  }

  Future<void> _saveTokenToFirestore(String token) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance
          .doc(FirestorePaths.deviceToken(user.uid, token))
          .set({
            'token': token,
            'uid': user.uid,
            'platform': defaultTargetPlatform.name,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Failed to save FCM token: $e');
    }
  }

  /// Removes the device token from Firestore on logout.
  Future<void> clearTokenOnLogout() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final token = await _messaging.getToken();
      if (token != null) {
        await FirebaseFirestore.instance
            .doc(FirestorePaths.deviceToken(user.uid, token))
            .delete();
      }
    } catch (e) {
      debugPrint('Failed to clear FCM token: $e');
    }
  }

  void _onForegroundMessage(RemoteMessage message) {
    debugPrint('Foreground message received: ${message.notification?.title}');

    final notification = message.notification;

    if (notification != null) {
      _localNotifications.show(
        id: notification.hashCode,
        title: notification.title,
        body: notification.body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'chawa_high_importance_channel', // Channel ID
            'High Importance Notifications', // Channel name
            channelDescription: 'Notifications for orders and alerts.',
            importance: Importance.max,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: message
            .data['route'], // Extract custom deep link route from payload
      );
    }
  }

  void _onMessageOpenedApp(RemoteMessage message) {
    debugPrint('Message opened app: ${message.data}');
    _handleDeepLink(message.data['route']);
  }

  void _onLocalNotificationTapped(NotificationResponse response) {
    final route = response.payload;
    _handleDeepLink(route);
  }

  void _handleDeepLink(String? route) {
    if (route == null || route.isEmpty) return;

    // Security: Validate deep-link routes against an allowlist
    final uri = Uri.tryParse(route);
    if (uri == null) return;
    
    // Only allow specific safe paths
    final safePaths = [
      '/customer/',
      '/seller/',
      '/rider/',
      '/chat',
      '/notifications'
    ];
    
    final path = uri.path;
    bool isAllowed = false;
    for (final safe in safePaths) {
      if (path.startsWith(safe)) {
        isAllowed = true;
        break;
      }
    }
    
    if (!isAllowed) {
      debugPrint('FCM Deep Link blocked (not in allowlist): $route');
      return;
    }

    debugPrint('FCM Deep Link Request: $route');

    // Defer navigation until the router is ready
    Future.delayed(const Duration(milliseconds: 500), () {
      final context = globalRootNavigatorKey.currentContext;
      if (context != null && context.mounted && FirebaseAuth.instance.currentUser != null) {
        context.go(route);
      }
    });
  }
}
