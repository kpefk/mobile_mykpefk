import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mykpefk/core/api/api_exception.dart';

DioException _error(int status, Object? data) {
  final request = RequestOptions(path: '/auth/login');
  return DioException(
    requestOptions: request,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: request, statusCode: status, data: data),
  );
}

void main() {
  test('повідомлення Nest з поля message', () {
    final e = ApiException.fromDio(
      _error(401, {
        'statusCode': 401,
        'message': 'Невірний email або пароль',
        'error': 'Unauthorized',
      }),
    );
    expect(e.message, 'Невірний email або пароль');
    expect(e.code, isNull);
  });

  test('масив помилок валідації', () {
    final e = ApiException.fromDio(
      _error(400, {
        'message': ['Некоректний формат email.', 'Пароль закороткий'],
      }),
    );
    expect(e.message, 'Некоректний формат email.\nПароль закороткий');
  });

  test('машинний код з поля error', () {
    final e = ApiException.fromDio(
      _error(401, {'error': 'account_not_found', 'message': 'Немає акаунта'}),
    );
    expect(e.code, 'account_not_found');
  });

  test('відмова reCAPTCHA голим рядком → зрозуміле пояснення', () {
    final e = ApiException.fromDio(
      _error(400, 'The response parameter is invalid or malformed.'),
    );
    expect(e.code, 'recaptcha_failed');
    expect(e.message, contains('App Check'));
  });

  test('інший голий рядок показується як є', () {
    final e = ApiException.fromDio(_error(400, 'Щось пішло не так'));
    expect(e.message, 'Щось пішло не так');
  });

  test(
    'HTML-заглушка хостингу (404 під час перезапуску) — без сирого HTML',
    () {
      const html =
          '<!doctype html>\n<html>\n<head>\n<title>404 Not Found</title>\n'
          '<style>body { margin: 0; }</style></head><body>404</body></html>';
      final e = ApiException.fromDio(_error(404, html));
      expect(e.code, 'server_unavailable');
      expect(
        e.message,
        'Сервер тимчасово недоступний. Спробуйте ще раз за хвилину.',
      );
      expect(e.message, isNot(contains('<')));
    },
  );

  test('довгий багаторядковий текст — запасне повідомлення за статусом', () {
    final e = ApiException.fromDio(_error(502, 'line 1\nline 2\nline 3'));
    expect(e.message, 'Помилка сервера. Спробуйте пізніше.');
  });
}
