import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../firebase_options.dart';
import 'auth_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  debugPrint('HYELL background push: ${message.messageId}');
}

class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const String _notificationIcon = 'ic_hyell_notification';

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'hyell_notifications',
    'HYELL Notifications',
    description: 'Wallet, data, airtime and security updates.',
    importance: Importance.max,
  );

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    // Initialize local notifications with HYELL icon.
    await _localNotifications.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings(
          '@drawable/ic_hyell_notification',
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        debugPrint('HYELL notification tapped: ${response.payload}');
      },
    );

    // Create Android notification channel.
    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await androidPlugin?.createNotificationChannel(_channel);

    // Request notification permission.
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    // Handle notifications received while app is open.
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle notifications opened from background.
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // Handle notifications that launch the app.
    final initialMessage = await _messaging.getInitialMessage();

    if (initialMessage != null) {
      _handleNotificationTap(initialMessage);
    }

    // Register refreshed tokens only when authenticated.
    _messaging.onTokenRefresh.listen((newToken) async {
      try {
        final accessToken = await AuthService.getAccessToken();

        if (accessToken != null && accessToken.isNotEmpty) {
          await AuthService.registerPushDeviceToken(newToken);
        }
      } catch (error) {
        debugPrint('HYELL token refresh registration failed: $error');
      }
    });

    _initialized = true;

    debugPrint('HYELL push notification service initialized.');
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final notification = message.notification;

    final title =
        notification?.title ?? message.data['title']?.toString() ?? 'HYELL';

    final body =
        notification?.body ?? message.data['message']?.toString() ?? '';

    if (body.isEmpty) return;

    await _localNotifications.show(
      notification?.hashCode ?? message.messageId.hashCode,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.max,
          priority: Priority.high,

          // HYELL notification icon.
          icon: _notificationIcon,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  void _handleNotificationTap(RemoteMessage message) {
    debugPrint('HYELL push opened: ${message.data}');
  }

  Future<String?> getToken() async {
    try {
      return await _messaging.getToken();
    } catch (error) {
      debugPrint('HYELL FCM token retrieval failed: $error');
      return null;
    }
  }
}
