import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env.dart';
import '../firebase/app_check.dart';
import 'api_exception.dart';
import 'secure_cookie_storage.dart';

export 'api_exception.dart';

/// Сховище cookie з сесією бекенду (`express-session`).
final cookieJarProvider = Provider<CookieJar>(
  (ref) => PersistCookieJar(storage: SecureCookieStorage()),
);

/// HTTP-клієнт бекенду. Сесійна cookie додається до кожного запиту
/// автоматично; помилки приходять як [ApiException].
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: Env.apiUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
      headers: {Headers.acceptHeader: Headers.jsonContentType},
    ),
  );

  dio.interceptors.addAll([
    CookieManager(ref.watch(cookieJarProvider)),
    AppCheckInterceptor(),
  ]);

  ref.onDispose(dio.close);
  return dio;
});

/// Виконує запит і перетворює помилку dio на [ApiException].
Future<T> guardApi<T>(Future<T> Function() request) async {
  try {
    return await request();
  } on DioException catch (e, stack) {
    Error.throwWithStackTrace(ApiException.fromDio(e), stack);
  }
}
