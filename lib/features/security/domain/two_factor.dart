/// Двофакторна автентифікація — `src/auth/two-factor-auth` бекенду
/// (`TwoFactorSettingsService`).
library;

import 'dart:convert';
import 'dart:typed_data';

/// `TwoFactorMethod` у `schema.prisma`.
enum TwoFactorMethod {
  none('Вимкнено'),
  email('Код на email'),
  totp('Застосунок-автентифікатор');

  const TwoFactorMethod(this.label);

  final String label;

  static TwoFactorMethod fromApi(Object? v) => switch (v) {
    'EMAIL' => email,
    'TOTP' => totp,
    _ => none,
  };
}

/// `GET /auth/2fa/status` → `{ method, totpVerified, email }` (email
/// замаскований: `ol***@kpefk.com.ua`).
class TwoFactorStatus {
  const TwoFactorStatus({
    required this.method,
    required this.totpVerified,
    required this.maskedEmail,
  });

  factory TwoFactorStatus.fromJson(Map<String, dynamic> json) =>
      TwoFactorStatus(
        method: TwoFactorMethod.fromApi(json['method']),
        totpVerified: json['totpVerified'] == true,
        maskedEmail: json['email'] as String? ?? '',
      );

  final TwoFactorMethod method;
  final bool totpVerified;
  final String maskedEmail;

  bool get enabled => method != TwoFactorMethod.none;
}

/// `POST /auth/2fa/totp/setup` → `{ secret, otpauthUrl, qrCodeDataUrl }`.
/// QR бекенд віддає готовою PNG у data-URL (`qrcode.toDataURL`) — її
/// декодуємо без додаткових пакетів; секрет можна й переписати вручну.
class TotpSetup {
  const TotpSetup({required this.secret, required this.otpauthUrl, this.qrPng});

  factory TotpSetup.fromJson(Map<String, dynamic> json) => TotpSetup(
    secret: json['secret'] as String,
    otpauthUrl: json['otpauthUrl'] as String? ?? '',
    qrPng: decodeDataUrl(json['qrCodeDataUrl']),
  );

  final String secret;
  final String otpauthUrl;

  /// PNG із QR-кодом або `null`, якщо data-URL відсутній чи пошкоджений.
  final Uint8List? qrPng;

  /// `data:image/png;base64,…` → байти.
  static Uint8List? decodeDataUrl(Object? value) {
    if (value is! String) return null;
    final comma = value.indexOf(',');
    if (!value.startsWith('data:') || comma < 0) return null;
    if (!value.substring(0, comma).endsWith(';base64')) return null;
    try {
      return base64Decode(value.substring(comma + 1));
    } on FormatException {
      return null;
    }
  }

  /// Секрет групами по 4 символи — так його легше переписати.
  String get groupedSecret {
    final s = secret.replaceAll(' ', '');
    final parts = <String>[
      for (var i = 0; i < s.length; i += 4)
        s.substring(i, i + 4 > s.length ? s.length : i + 4),
    ];
    return parts.join(' ');
  }
}
