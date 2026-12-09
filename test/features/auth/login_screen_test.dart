import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mykpefk/core/theme/app_theme.dart';
import 'package:mobile_mykpefk/features/auth/presentation/login_screen.dart';
import 'package:mobile_mykpefk/features/auth/presentation/validators.dart';

void main() {
  Future<void> pumpLogin(WidgetTester tester, {ThemeData? theme}) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          home: const LoginScreen(),
        ),
      ),
    );
  }

  testWidgets('показує елементи макета «Auth / Вхід»', (tester) async {
    await pumpLogin(tester);

    expect(find.text('Вхід в систему'), findsOneWidget);
    expect(find.text('Забули пароль?'), findsOneWidget);
    expect(find.text('Увійти'), findsOneWidget);
    expect(find.text('Увійти через Google'), findsOneWidget);
    expect(find.text('Зареєструватися'), findsOneWidget);
  });

  testWidgets('порожня форма не надсилається й показує помилки', (
    tester,
  ) async {
    await pumpLogin(tester);

    await tester.tap(find.text('Увійти'));
    await tester.pump();

    expect(find.text('Введіть email'), findsOneWidget);
    expect(find.text('Пароль не може бути порожнім'), findsOneWidget);
  });

  testWidgets('рендериться в темній темі', (tester) async {
    await pumpLogin(tester, theme: AppTheme.dark);
    expect(tester.takeException(), isNull);
    expect(find.text('Вхід в систему'), findsOneWidget);
  });

  group('AuthValidators', () {
    test('email', () {
      expect(AuthValidators.email(''), isNotNull);
      expect(AuthValidators.email('student'), isNotNull);
      expect(AuthValidators.email(' my@kpefk.com.ua '), isNull);
    });

    test('новий пароль — як RegisterStudentDto', () {
      expect(AuthValidators.newPassword('short1A'), isNotNull);
      expect(AuthValidators.newPassword('alllowercase1'), isNotNull);
      expect(AuthValidators.newPassword('NoDigitsHere'), isNotNull);
      expect(AuthValidators.newPassword('Valid1234'), isNull);
    });

    test('РНОКПП — 10 цифр', () {
      expect(AuthValidators.rnokpp('123456789'), isNotNull);
      expect(AuthValidators.rnokpp('12345678ab'), isNotNull);
      expect(AuthValidators.rnokpp('1234567890'), isNull);
    });
  });
}
