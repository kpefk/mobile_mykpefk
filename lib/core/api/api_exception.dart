import 'package:dio/dio.dart';

/// Помилка запиту до бекенду з повідомленням, придатним для показу людині.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.code,
    this.details = const {},
  });

  /// Перетворює [DioException] на [ApiException].
  ///
  /// Бекенд (NestJS) повертає `{ statusCode, message, error }`, де `message` —
  /// рядок або масив рядків (помилки валідації DTO), а `error` для деяких
  /// маршрутів — машинний код (`account_not_found`, `two_factor_required`…).
  factory ApiException.fromDio(DioException e) {
    final response = e.response;
    if (response == null) {
      return switch (e.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => const ApiException(
          'Сервер не відповідає. Спробуйте ще раз.',
        ),
        DioExceptionType.cancel => const ApiException('Запит скасовано.'),
        _ => const ApiException(
          'Немає з\'єднання з сервером. Перевірте інтернет.',
        ),
      };
    }

    final status = response.statusCode;
    final data = response.data;
    String? message;
    String? code;
    var details = const <String, Object?>{};
    if (data is Map) {
      details = Map<String, Object?>.unmodifiable(
        data.map((k, v) => MapEntry('$k', v)),
      );
      final raw = data['message'];
      if (raw is String && raw.isNotEmpty) {
        message = raw;
      } else if (raw is List && raw.isNotEmpty) {
        message = raw.whereType<String>().join('\n');
      }
      final error = data['error'];
      // Nest кладе в `error` і назву статусу ("Unauthorized") — машинним кодом
      // вважаємо лише snake_case.
      if (error is String && RegExp(r'^[a-z0-9_]+$').hasMatch(error)) {
        code = error;
      }
    } else if (data is String && _looksLikeHtml(data)) {
      // Не бекенд, а сторінка-заглушка хостингу чи проксі (напр. «404 Not
      // Found» під час перезапуску сервера) — сирий HTML людині не показуємо.
      return ApiException(
        'Сервер тимчасово недоступний. Спробуйте ще раз за хвилину.',
        statusCode: status,
        code: 'server_unavailable',
      );
    } else if (data is String && _isShortText(data)) {
      // Деякі відмови приходять голим JSON-рядком, напр. reCAPTCHA (400).
      message = data.trim();
    }

    // Відмова reCAPTCHA (англійською, з @nestlab/google-recaptcha): у
    // мобільному застосунку капчі немає, її заміняє Firebase App Check.
    if (status == 400 && message != null && _isRecaptchaError(message)) {
      return ApiException(
        'Сервер не прийняв запит від застосунку: потрібна перевірка '
        'Firebase App Check, яка в цій збірці ще не налаштована.',
        statusCode: status,
        code: 'recaptcha_failed',
      );
    }

    return ApiException(
      message ?? _fallbackMessage(status),
      statusCode: status,
      code: code,
      details: details,
    );
  }

  final String message;
  final int? statusCode;
  final String? code;

  /// Тіло відповіді-помилки як є (напр. `method` у `two_factor_required`).
  final Map<String, Object?> details;

  bool get isUnauthorized => statusCode == 401;

  static bool _looksLikeHtml(String body) {
    final head = body.trimLeft().toLowerCase();
    return head.startsWith('<!doctype') ||
        head.startsWith('<html') ||
        head.startsWith('<?xml') ||
        head.startsWith('<');
  }

  /// Короткий однорядковий текст, придатний для показу як є.
  static bool _isShortText(String body) {
    final t = body.trim();
    return t.isNotEmpty && t.length <= 300 && !t.contains('\n');
  }

  static bool _isRecaptchaError(String message) {
    final m = message.toLowerCase();
    return m.contains('recaptcha') ||
        m.contains('response parameter') ||
        m.contains('captcha');
  }

  static String _fallbackMessage(int? status) => switch (status) {
    400 => 'Перевірте введені дані.',
    401 => 'Потрібно увійти в систему.',
    403 => 'Недостатньо прав.',
    404 => 'Не знайдено.',
    429 => 'Забагато спроб. Зачекайте хвилину й спробуйте знову.',
    _ when status != null && status >= 500 =>
      'Помилка сервера. Спробуйте пізніше.',
    _ => 'Не вдалося виконати запит.',
  };

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}
