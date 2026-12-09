import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_info.dart';
import '../../../core/push/push_messaging.dart';
import '../data/notifications_repository.dart';

/// Реєстрація FCM-токена пристрою на бекенді. Помилки не виходять назовні:
/// без реєстрації застосунок працює, лише не отримує push (на production
/// `main` маршруту ще немає — 404 лише логуємо).
final pushRegistrationProvider = Provider<PushRegistration>(
  PushRegistration.new,
);

class PushRegistration {
  PushRegistration(this._ref);

  final Ref _ref;

  /// Токен, зареєстрований для поточного акаунта.
  String? registeredToken;

  NotificationsRepository get _repo =>
      _ref.read(notificationsRepositoryProvider);

  /// `POST /notifications/devices`. `true` — зареєстровано.
  Future<bool> register(String token) async {
    try {
      await _repo.registerDevice(
        token: token,
        platform: 'ANDROID',
        appVersion: appVersion,
      );
      registeredToken = token;
      return true;
    } on Object catch (e) {
      debugPrint('Push: токен не зареєстровано: $e');
      return false;
    }
  }

  /// Перед виходом: `DELETE /notifications/devices/:token`, щоб на цей
  /// телефон не приходили push попереднього акаунта. Не довше 5 с.
  Future<void> unregister() async {
    final token =
        registeredToken ?? await _ref.read(pushMessagingProvider).getToken();
    registeredToken = null;
    if (token == null) return;
    try {
      await _repo.removeDevice(token).timeout(const Duration(seconds: 5));
    } on Object catch (e) {
      debugPrint('Push: токен не видалено: $e');
    }
  }
}
