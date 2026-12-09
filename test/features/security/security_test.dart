import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_mykpefk/app/router.dart';
import 'package:mobile_mykpefk/app/routes.dart';
import 'package:mobile_mykpefk/core/widgets/otp_input.dart';
import 'package:mobile_mykpefk/features/security/domain/security_validators.dart';
import 'package:mobile_mykpefk/features/security/domain/two_factor.dart';

import '../../support/fakes.dart';
import '../../support/pump.dart';

void main() {
  setUpAll(() => initializeDateFormatting('uk'));

  group('моделі 2FA (DTO TwoFactorSettingsService)', () {
    test('статус', () {
      final s = TwoFactorStatus.fromJson({
        'method': 'TOTP',
        'totpVerified': true,
        'email': 'ol***@kpefk.com.ua',
      });
      expect(s.method, TwoFactorMethod.totp);
      expect(s.enabled, isTrue);
      expect(s.maskedEmail, 'ol***@kpefk.com.ua');
      expect(
        TwoFactorStatus.fromJson({'method': 'NONE', 'email': 'x'}).enabled,
        isFalse,
      );
      expect(TwoFactorMethod.fromApi('EMAIL'), TwoFactorMethod.email);
      expect(TwoFactorMethod.fromApi(null), TwoFactorMethod.none);
    });

    test('налаштування TOTP: ключ групами й QR із data-URL', () {
      final setup = TotpSetup.fromJson({
        'secret': 'JBSWY3DPEHPK3PXPAB',
        'otpauthUrl': 'otpauth://totp/x',
        'qrCodeDataUrl': 'data:image/png;base64,AQID',
      });
      expect(setup.groupedSecret, 'JBSW Y3DP EHPK 3PXP AB');
      expect(setup.qrPng, [1, 2, 3]);
      expect(TotpSetup.decodeDataUrl('https://x/qr.png'), isNull);
      expect(TotpSetup.decodeDataUrl('data:image/png;base64,@@@'), isNull);
      expect(TotpSetup.decodeDataUrl(null), isNull);
    });
  });

  group('перевірки форм (ChangePasswordDto, RequestEmailChangeDto)', () {
    test('пароль', () {
      expect(SecurityValidators.currentPassword(''), isNotNull);
      expect(SecurityValidators.newPassword('short', current: 'a'), 'Мінімум 8 символів');
      expect(
        SecurityValidators.newPassword('Same12345', current: 'Same12345'),
        isNotNull,
      );
      expect(SecurityValidators.newPassword('newpassword', current: 'old'), isNull);
      expect(SecurityValidators.repeat('a', 'b'), 'Паролі не збігаються');
      expect(SecurityValidators.repeat('a', 'a'), isNull);
    });

    test('email і код', () {
      expect(SecurityValidators.newEmail('bad'), isNotNull);
      expect(
        SecurityValidators.newEmail('A@kpefk.com.ua', current: 'a@kpefk.com.ua'),
        'Це ваша поточна адреса',
      );
      expect(SecurityValidators.newEmail('b@kpefk.com.ua', current: 'a@x.ua'), isNull);
      expect(SecurityValidators.totpCode('12345'), isNotNull);
      expect(SecurityValidators.totpCode('123456'), isNull);
    });
  });

  group('екрани', () {
    Future<GoRouter> pump(
      WidgetTester tester,
      FakeSecurityRepository repo, {
      String initial = Routes.securitySettings,
    }) => pumpRoutes(
      tester,
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SizedBox()),
        securityRoute(),
      ],
      initial: initial,
      overrides: fakeOverrides(security: repo),
    );

    testWidgets('2FA вимкнено: два способи увімкнення; email → увімкнено',
        (tester) async {
      final repo = FakeSecurityRepository();
      await pump(tester, repo);
      expect(find.text('Вимкнено'), findsOneWidget);
      expect(find.text('Підключити автентифікатор'), findsOneWidget);

      await tester.tap(find.text('Отримувати код на email'));
      await tester.pumpAndSettle();
      expect(find.text('Увімкнути код на email?'), findsOneWidget);
      await tester.tap(find.text('Увімкнути'));
      await tester.pumpAndSettle();
      expect(repo.calls, ['enableEmail']);
      expect(find.text('Код на email'), findsOneWidget);
      expect(find.textContaining('зверніться до адміністратора'), findsOneWidget);
    });

    testWidgets('TOTP: вимкнення з кодом', (tester) async {
      final repo = FakeSecurityRepository(method: 'TOTP');
      await pump(tester, repo);
      await tester.tap(find.text('Вимкнути 2FA'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Вимкнути'));
      await tester.pumpAndSettle();
      expect(find.text('Введіть 6 цифр коду'), findsOneWidget);
      expect(repo.calls, isEmpty);

      await tester.enterText(find.byType(TextField).last, '123456');
      await tester.tap(find.text('Вимкнути'));
      await tester.pumpAndSettle();
      expect(repo.calls, ['disableTotp:123456']);
      expect(find.text('Підключити автентифікатор'), findsOneWidget);
    });

    testWidgets('підключення автентифікатора: ключ і підтвердження',
        (tester) async {
      final repo = FakeSecurityRepository();
      await pump(tester, repo);
      await tester.tap(find.text('Підключити автентифікатор'));
      await tester.pumpAndSettle();
      expect(repo.calls, ['startTotp']);
      expect(find.text('JBSW Y3DP EHPK 3PXP'), findsOneWidget);

      await tester.enterText(
        find.descendant(of: find.byType(OtpInput), matching: find.byType(EditableText)),
        '654321',
      );
      await tester.pumpAndSettle();
      expect(repo.calls.last, 'confirmTotp:654321');
      expect(find.text('Застосунок-автентифікатор'), findsOneWidget);
    });

    testWidgets('зміна пароля: перевірки й запит', (tester) async {
      final repo = FakeSecurityRepository();
      await pump(tester, repo, initial: Routes.changePassword);
      await tester.tap(find.text('Зберегти пароль'));
      await tester.pumpAndSettle();
      expect(find.text('Введіть поточний пароль'), findsOneWidget);
      expect(repo.calls, isEmpty);

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'OldPass123');
      await tester.enterText(fields.at(1), 'NewPass123');
      await tester.enterText(fields.at(2), 'NewPass12');
      await tester.tap(find.text('Зберегти пароль'));
      await tester.pumpAndSettle();
      expect(find.text('Паролі не збігаються'), findsOneWidget);

      await tester.enterText(fields.at(2), 'NewPass123');
      await tester.tap(find.text('Зберегти пароль'));
      await tester.pumpAndSettle();
      expect(repo.calls, ['changePassword:OldPass123>NewPass123']);
    });

    testWidgets('зміна пароля: помилка бекенду показується', (tester) async {
      final repo = FakeSecurityRepository(error: Exception('x'));
      await pump(tester, repo, initial: Routes.changePassword);
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'wrong');
      await tester.enterText(fields.at(1), 'NewPass123');
      await tester.enterText(fields.at(2), 'NewPass123');
      await tester.tap(find.text('Зберегти пароль'));
      await tester.pumpAndSettle();
      expect(find.text('Зберегти пароль'), findsOneWidget);
      expect(repo.calls, hasLength(1));
    });

    testWidgets('зміна email → «Перевірте пошту»', (tester) async {
      final repo = FakeSecurityRepository();
      await pump(tester, repo, initial: Routes.changeEmail);
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'o.koval@kpefk.com.ua');
      await tester.enterText(fields.at(1), 'pass');
      await tester.tap(find.text('Надіслати лист'));
      await tester.pumpAndSettle();
      expect(find.text('Це ваша поточна адреса'), findsOneWidget);

      await tester.enterText(fields.at(0), 'new@kpefk.com.ua');
      await tester.tap(find.text('Надіслати лист'));
      await tester.pumpAndSettle();
      expect(repo.calls, ['requestEmailChange:new@kpefk.com.ua']);
      expect(find.text('Перевірте пошту'), findsOneWidget);
    });
  });
}
