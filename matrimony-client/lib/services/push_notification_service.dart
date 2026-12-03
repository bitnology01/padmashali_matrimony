import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'api_client.dart';
import 'client_store.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  String? _cachedToken;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'padmashali_high_importance',
    'Match & Payment Notifications',
    description: 'Notifications for match requests, responses, and payments.',
    importance: Importance.high,
  );

  Future<void> init() async {
    if (_initialized) return;
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }

    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings();
      await _localNotifications.initialize(
        const InitializationSettings(android: androidInit, iOS: darwinInit),
      );

      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_channel);

      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notif = message.notification;
        if (notif != null) {
          _localNotifications.show(
            notif.hashCode,
            notif.title ?? 'Padmashali Matrimony',
            notif.body ?? '',
            NotificationDetails(
              android: AndroidNotificationDetails(
                _channel.id,
                _channel.name,
                channelDescription: _channel.description,
                importance: Importance.high,
                priority: Priority.high,
              ),
              iOS: const DarwinNotificationDetails(),
            ),
          );
        }
        final role = ClientStore.instance.role;
        if (role != null) {
          ClientStore.instance.loadAll(role);
        }
      });

      _cachedToken = await messaging.getToken();
      messaging.onTokenRefresh.listen((newToken) {
        _cachedToken = newToken;
        registerTokenWithBackend();
      });

      FirebaseMessaging.onMessageOpenedApp.listen((_) {
        final role = ClientStore.instance.role;
        if (role != null) {
          ClientStore.instance.loadAll(role);
        }
      });

      _initialized = true;
    } catch (e) {
      debugPrint('PushNotificationService init skipped: $e');
    }
  }

  Future<void> registerTokenWithBackend() async {
    if (!_initialized) return;
    try {
      _cachedToken ??= await FirebaseMessaging.instance.getToken();
      final token = _cachedToken;
      if (token == null || token.isEmpty) return;
      final platform =
          defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
      await ClientApiClient.instance.post(
        '/api/notifications/device-token',
        body: {'fcm_token': token, 'platform': platform},
      );
    } catch (e) {
      debugPrint('FCM token registration skipped: $e');
    }
  }
}
