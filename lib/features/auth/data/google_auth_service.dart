import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/config/env.dart';

final googleAuthServiceProvider = Provider<GoogleAuthService>(
  (ref) => GoogleAuthService(),
);

/// Користувач закрив вікно вибору акаунта — це не помилка.
class GoogleSignInCancelled implements Exception {
  const GoogleSignInCancelled();
}

/// Результат вибору Google-акаунта: ID-токен для бекенду і пошта (для
/// підказки «код надіслано на …» на кроці 2FA).
class GoogleCredential {
  const GoogleCredential({required this.idToken, required this.email});

  final String idToken;
  final String email;
}

/// Нативний Google Sign-In: повертає ID-токен для бекенду.
class GoogleAuthService {
  Future<void>? _init;

  Future<void> _ensureInitialized() =>
      _init ??= GoogleSignIn.instance.initialize(
        clientId: Platform.isIOS && Env.googleIosClientId.isNotEmpty
            ? Env.googleIosClientId
            : null,
        serverClientId: Env.googleServerClientId.isEmpty
            ? null
            : Env.googleServerClientId,
      );

  /// Відкриває вибір Google-акаунта й повертає його ID-токен і пошту.
  ///
  /// Кидає [GoogleSignInCancelled], якщо користувач скасував вибір, і
  /// [StateError] з поясненням, якщо Google Sign-In не налаштований.
  Future<GoogleCredential> obtainIdToken() async {
    try {
      await _ensureInitialized();
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw StateError(
          'Вхід через Google не підтримується на цьому пристрої.',
        );
      }
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: const ['email'],
      );
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw StateError(
          'Google не повернув ID-токен. Перевірте GOOGLE_SERVER_CLIENT_ID.',
        );
      }
      return GoogleCredential(idToken: idToken, email: account.email);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        throw const GoogleSignInCancelled();
      }
      throw StateError(switch (e.code) {
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError =>
          'Вхід через Google не налаштований у цій збірці.',
        _ => 'Не вдалося увійти через Google. Спробуйте ще раз.',
      });
    } finally {
      // Сесію веде бекенд; локальний вхід Google не тримаємо, щоб наступного
      // разу можна було обрати інший акаунт.
      if (_init != null) {
        await GoogleSignIn.instance.signOut().catchError((_) {});
      }
    }
  }
}
