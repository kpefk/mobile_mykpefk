import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../config/env.dart';

/// Заголовок, у якому бекенд чекає токен App Check (`APP_CHECK_HEADER`).
const appCheckHeader = 'X-Firebase-AppCheck';

/// Чи вдалося запустити Firebase. Без нього застосунок працює, але
/// production-бекенд відхилятиме вхід (reCAPTCHA без заміни).
bool _firebaseReady = false;

/// Firebase запущено (Android із `google-services.json`).
bool get firebaseReady => _firebaseReady;

/// Ініціалізує Firebase і App Check. Помилка не зупиняє запуск застосунку.
///
/// Поки що лише Android: для iOS ще немає `GoogleService-Info.plist`.
Future<void> initFirebase() async {
  if (!Platform.isAndroid) return;
  try {
    await Firebase.initializeApp();
    await FirebaseAppCheck.instance.activate(
      providerAndroid: Env.appCheckDebugToken.isNotEmpty
          ? const AndroidDebugProvider(debugToken: Env.appCheckDebugToken)
          : const AndroidPlayIntegrityProvider(),
    );
    _firebaseReady = true;
  } catch (e, stack) {
    debugPrint('Firebase/App Check не ініціалізовано: $e\n$stack');
  }
}

/// Додає токен App Check до публічних маршрутів `/auth/*`, які на бекенді
/// захищені reCAPTCHA (вхід, реєстрація, відновлення пароля).
class AppCheckInterceptor extends Interceptor {
  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_firebaseReady && options.path.startsWith('/auth/')) {
      try {
        final token = await FirebaseAppCheck.instance.getToken();
        if (token != null) options.headers[appCheckHeader] = token;
      } catch (e) {
        // Без токена запит піде як є — бекенд поверне зрозумілу відмову.
        debugPrint('App Check токен не отримано: $e');
      }
    }
    handler.next(options);
  }
}
