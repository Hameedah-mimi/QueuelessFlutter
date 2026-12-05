import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'api_client.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  final _fcm = FirebaseMessaging.instance;
  final _local = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  String? _currentToken;
  void Function(Map<String, dynamic> data)? _onTap;

  static const _channel = AndroidNotificationChannel(
    'queueless_high_importance',
    'QueueLess Alerts',
    description: 'Booking confirmations, reminders, and messages.',
    importance: Importance.high,
  );

  void setTapHandler(void Function(Map<String, dynamic> data) handler) {
    _onTap = handler;
  }

  Future<void> init({
    required ApiClient api,
    void Function(Map<String, dynamic> data)? onNotificationTap,
  }) async {
    if (onNotificationTap != null) {
      _onTap = onNotificationTap;
    }
    if (Firebase.apps.isEmpty) return;

    if (_initialized) {
      await syncToken(api);
      return;
    }
    _initialized = true;

    try {
      if (!kIsWeb) {
        FirebaseMessaging.onBackgroundMessage(
          firebaseMessagingBackgroundHandler,
        );
      }

      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
      );

      await _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(_channel);

      await _fcm.requestPermission(alert: true, badge: true, sound: true);
      await _fcm.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      await syncToken(api);

      _fcm.onTokenRefresh.listen((newToken) {
        _registerWithBackend(api, newToken);
      });

      FirebaseMessaging.onMessage.listen((message) {
        final n = message.notification;
        if (n == null) return;
        _local.show(
          id: (message.messageId ?? n.title ?? '').hashCode & 0x7fffffff,
          title: n.title,
          body: n.body,
          notificationDetails: NotificationDetails(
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
      });

      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        _onTap?.call(message.data);
      });

      final initial = await _fcm.getInitialMessage();
      if (initial != null) {
        _onTap?.call(initial.data);
      }
    } catch (e) {
      debugPrint('PushNotificationService init error: $e');
    }
  }

  Future<void> syncToken(ApiClient api) async {
    if (Firebase.apps.isEmpty) return;
    try {
      final token = await _fcm.getToken();
      if (token != null && token.isNotEmpty) {
        await _registerWithBackend(api, token);
      }
    } catch (e) {
      debugPrint('FCM getToken skipped: $e');
    }
  }

  Future<void> _registerWithBackend(ApiClient api, String token) async {
    _currentToken = token;
    final platform = kIsWeb
        ? 'web'
        : switch (defaultTargetPlatform) {
            TargetPlatform.iOS => 'ios',
            TargetPlatform.android => 'android',
            _ => 'web',
          };
    try {
      await api.dio.post(
        '/notifications/devices/',
        data: {'token': token, 'platform': platform},
      );
    } catch (e) {
      debugPrint('Device token sync failed: $e');
    }
  }

  Future<void> unregister(ApiClient api) async {
    if (Firebase.apps.isEmpty) return;
    try {
      final token = _currentToken ?? await _fcm.getToken();
      if (token == null || token.isEmpty) return;
      await api.dio.post(
        '/notifications/devices/unregister/',
        data: {'token': token},
      );
    } catch (_) {}
  }
}
