import 'dart:convert';
import 'dart:typed_data';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mykpefk/core/api/api_client.dart';
import 'package:mobile_mykpefk/features/auth/application/session_controller.dart';
import 'package:mobile_mykpefk/features/auth/data/auth_repository.dart';
import 'package:mobile_mykpefk/features/auth/data/google_auth_service.dart';

/// Підмінний бекенд для `POST /auth/oauth/google/mobile` (контракт da08091):
/// акаунт із 2FA без `code` → 401 `two_factor_required` + `method`;
/// з правильним `code` → 200 `{ user }`.
class _GoogleBackend implements HttpClientAdapter {
  _GoogleBackend({required this.method});

  static const validCode = '123456';

  final String? method;
  final requests = <Map<String, dynamic>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path == '/auth/profile') {
      return _json(401, {'statusCode': 401, 'message': 'Не авторизовано'});
    }
    final body = Map<String, dynamic>.from(options.data as Map);
    requests.add(body);
    final code = body['code'];
    if (method != null && code == null) {
      return _json(401, {
        'statusCode': 401,
        'error': 'two_factor_required',
        'method': method,
        'message': 'Введіть код, щоб завершити вхід.',
      });
    }
    if (method != null && code != validCode) {
      return _json(401, {
        'statusCode': 401,
        'message': 'Невірний код.',
        'error': 'Unauthorized',
      });
    }
    return _json(200, {
      'user': {'id': 'u1', 'email': 'teacher@kpefk.com.ua', 'role': 'TEACHER'},
    });
  }

  ResponseBody _json(int status, Object body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

class _FakeGoogle extends GoogleAuthService {
  @override
  Future<GoogleCredential> obtainIdToken() async => const GoogleCredential(
    idToken: 'id-token',
    email: 'teacher@kpefk.com.ua',
  );
}

ProviderContainer _container(_GoogleBackend backend) {
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..httpClientAdapter = backend;
  final container = ProviderContainer(
    overrides: [
      dioProvider.overrideWithValue(dio),
      cookieJarProvider.overrideWithValue(CookieJar()),
      googleAuthServiceProvider.overrideWithValue(_FakeGoogle()),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('акаунт без 2FA — сесія одразу', () async {
    final backend = _GoogleBackend(method: null);
    final c = _container(backend);
    await c.read(sessionProvider.future);

    final result = await c.read(sessionProvider.notifier).loginWithGoogle();

    expect(result, isA<LoginSuccess>());
    expect(c.read(sessionProvider).value?.id, 'u1');
    expect(c.read(pendingLoginProvider), isNull);
  });

  test('акаунт з 2FA (EMAIL): код → сесія з тим самим ID-токеном', () async {
    final backend = _GoogleBackend(method: 'EMAIL');
    final c = _container(backend);
    await c.read(sessionProvider.future);
    final session = c.read(sessionProvider.notifier);

    final first = await session.loginWithGoogle();
    expect(first, isA<TwoFactorRequired>());
    expect((first as TwoFactorRequired).method, TwoFactorMethod.email);
    expect(c.read(sessionProvider).value, isNull);

    final pending = c.read(pendingLoginProvider)!;
    expect(pending.viaGoogle, isTrue);
    expect(pending.email, 'teacher@kpefk.com.ua');

    final second = await session.confirmTwoFactor(pending, '123456');
    expect(second, isA<LoginSuccess>());
    expect(c.read(sessionProvider).value?.id, 'u1');
    expect(backend.requests.last, {'idToken': 'id-token', 'code': '123456'});
  });

  test('акаунт з 2FA (TOTP): метод розпізнано', () async {
    final c = _container(_GoogleBackend(method: 'TOTP'));
    await c.read(sessionProvider.future);

    final result = await c.read(sessionProvider.notifier).loginWithGoogle();

    expect((result as TwoFactorRequired).method, TwoFactorMethod.totp);
    expect(c.read(pendingLoginProvider)!.method, TwoFactorMethod.totp);
  });

  test('хибний код — помилка, сесії немає', () async {
    final c = _container(_GoogleBackend(method: 'EMAIL'));
    await c.read(sessionProvider.future);
    final session = c.read(sessionProvider.notifier);
    await session.loginWithGoogle();

    await expectLater(
      session.confirmTwoFactor(c.read(pendingLoginProvider)!, '000000'),
      throwsA(isA<ApiException>()),
    );
    expect(c.read(sessionProvider).value, isNull);
  });

  test('«надіслати повторно» — запит без коду з тим самим токеном', () async {
    final backend = _GoogleBackend(method: 'EMAIL');
    final c = _container(backend);
    await c.read(sessionProvider.future);
    final session = c.read(sessionProvider.notifier);
    await session.loginWithGoogle();

    await session.resendTwoFactor(c.read(pendingLoginProvider)!);

    expect(backend.requests, hasLength(2));
    expect(backend.requests.last, {'idToken': 'id-token'});
  });
}
