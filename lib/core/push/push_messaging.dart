import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../firebase/app_check.dart';
import 'firebase_push_messaging.dart';

/// Повідомлення push: текст і `data` (усі значення — рядки; див. README
/// «Сповіщення»: `notificationId`, `type`, `route`, …).
class PushMessage {
  const PushMessage({this.title, this.body, this.data = const {}});

  final String? title;
  final String? body;
  final Map<String, String> data;
}

/// Абстракція над FCM і локальними сповіщеннями — щоб логіку реєстрації
/// пристрою й переходів можна було тестувати без Firebase.
abstract class PushMessaging {
  /// Запит дозволу на сповіщення (Android 13+). `true` — дозволено.
  Future<bool> requestPermission();

  Future<String?> getToken();

  Stream<String> get onTokenRefresh;

  /// Повідомлення, що прийшло, коли застосунок відкритий (FCM сам його не
  /// показує).
  Stream<PushMessage> get onForegroundMessage;

  /// Натискання на системне сповіщення, коли застосунок був у фоні.
  Stream<PushMessage> get onMessageOpenedApp;

  /// Застосунок запущено натисканням на сповіщення (FCM або локальне).
  Future<PushMessage?> getInitialMessage();

  /// Натискання на локальне сповіщення (показане в [showForeground]).
  Stream<Map<String, String>> get onLocalTap;

  /// Показати повідомлення, що прийшло у відкритий застосунок.
  Future<void> showForeground(PushMessage message);
}

/// Без push (iOS поки що, тести, Firebase не запустився).
class NoopPushMessaging implements PushMessaging {
  const NoopPushMessaging();

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<String?> getToken() async => null;

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();

  @override
  Stream<PushMessage> get onForegroundMessage => const Stream.empty();

  @override
  Stream<PushMessage> get onMessageOpenedApp => const Stream.empty();

  @override
  Future<PushMessage?> getInitialMessage() async => null;

  @override
  Stream<Map<String, String>> get onLocalTap => const Stream.empty();

  @override
  Future<void> showForeground(PushMessage message) async {}
}

/// Реалізація push: Firebase на Android (після [initPush]), інакше — без push.
final pushMessagingProvider = Provider<PushMessaging>((ref) {
  if (Platform.isAndroid && firebaseReady && pushReady) {
    return FirebasePushMessaging.instance;
  }
  return const NoopPushMessaging();
});
