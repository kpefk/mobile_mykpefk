import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../firebase/app_check.dart';
import 'push_channels.dart';
import 'push_messaging.dart';

/// Push готовий (обробник фону, локальні сповіщення й канали налаштовано).
bool pushReady = false;

/// Обробник повідомлень у фоні / закритому застосунку. Повідомлення з
/// `notification` система показує сама (канал `mykpefk_default` з маніфесту);
/// тут достатньо ініціалізувати Firebase для плагіна.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

/// Налаштовує push після [initFirebase]. Дозвіл тут не питаємо — лише після
/// входу (див. `PushController`). Лише Android.
Future<void> initPush() async {
  if (!Platform.isAndroid || !firebaseReady) return;
  try {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await FirebasePushMessaging.instance._init();
    pushReady = true;
  } catch (e, stack) {
    debugPrint('Push не ініціалізовано: $e\n$stack');
  }
}

Map<String, String> _stringData(Map<String, dynamic> data) => {
  for (final e in data.entries)
    if (e.value != null) e.key: e.value.toString(),
};

PushMessage _fromRemote(RemoteMessage m) => PushMessage(
  title: m.notification?.title,
  body: m.notification?.body,
  data: _stringData(m.data),
);

/// FCM + flutter_local_notifications.
class FirebasePushMessaging implements PushMessaging {
  FirebasePushMessaging._();

  static final instance = FirebasePushMessaging._();

  final _local = FlutterLocalNotificationsPlugin();
  final _localTaps = StreamController<Map<String, String>>.broadcast();
  Map<String, String>? _launchTap;

  FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  Future<void> _init() async {
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(
          '@drawable/ic_stat_notification',
        ),
      ),
      onDidReceiveNotificationResponse: (r) {
        final data = _decode(r.payload);
        if (data != null) _localTaps.add(data);
      },
    );
    final android = _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    for (final c in pushChannels) {
      await android?.createNotificationChannel(
        AndroidNotificationChannel(
          c.id,
          c.name,
          description: c.description,
          importance: c.high ? Importance.high : Importance.defaultImportance,
        ),
      );
    }
    final launch = await _local.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      _launchTap = _decode(launch!.notificationResponse?.payload);
    }
  }

  static Map<String, String>? _decode(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      final json = jsonDecode(payload);
      return json is Map ? _stringData(Map<String, dynamic>.from(json)) : null;
    } on FormatException {
      return null;
    }
  }

  @override
  Future<bool> requestPermission() async {
    final s = await _fcm.requestPermission();
    return s.authorizationStatus == AuthorizationStatus.authorized ||
        s.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<String?> getToken() async {
    // Бекенд надсилає push за FCM registration token (`send({ token })`);
    // новий register()/onRegistered дає Firebase Installation ID — інший
    // ідентифікатор, бекенд його не приймає. Тому поки — getToken().
    // ignore: deprecated_member_use
    final token = await _fcm.getToken();
    // Для тестового push із Firebase Console (Messaging → Send test message).
    if (kDebugMode && token != null) debugPrint('FCM token: $token');
    return token;
  }

  @override
  // ignore: deprecated_member_use
  Stream<String> get onTokenRefresh => _fcm.onTokenRefresh;

  @override
  Stream<PushMessage> get onForegroundMessage =>
      FirebaseMessaging.onMessage.map(_fromRemote);

  @override
  Stream<PushMessage> get onMessageOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp.map(_fromRemote);

  @override
  Future<PushMessage?> getInitialMessage() async {
    final m = await _fcm.getInitialMessage();
    if (m != null) return _fromRemote(m);
    final tap = _launchTap;
    _launchTap = null;
    return tap == null ? null : PushMessage(data: tap);
  }

  @override
  Stream<Map<String, String>> get onLocalTap => _localTaps.stream;

  @override
  Future<void> showForeground(PushMessage message) async {
    final channel = channelForType(message.data['type']);
    final id =
        (message.data['notificationId'] ?? '${message.hashCode}').hashCode;
    await _local.show(
      id: id,
      title: message.title,
      body: message.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: channel.high
              ? Importance.high
              : Importance.defaultImportance,
          priority: channel.high ? Priority.high : Priority.defaultPriority,
          styleInformation: BigTextStyleInformation(message.body ?? ''),
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }
}
