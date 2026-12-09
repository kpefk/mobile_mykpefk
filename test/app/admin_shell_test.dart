import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_mykpefk/app/router.dart';
import 'package:mobile_mykpefk/app/routes.dart';
import 'package:mobile_mykpefk/core/theme/app_theme.dart';
import 'package:mobile_mykpefk/core/widgets/app_tab_bar.dart';
import 'package:mobile_mykpefk/core/widgets/user_row.dart';

import '../support/fakes.dart';

void main() {
  setUpAll(() => initializeDateFormatting('uk'));

  Future<GoRouter> pumpShell(
    WidgetTester tester, {
    List<Override>? overrides,
    String initial = Routes.home,
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(initialLocation: initial, routes: [mainShellRoute()]);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides ?? fakeOverrides(user: testAdmin),
        child: MaterialApp.router(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          locale: const Locale('uk', 'UA'),
          supportedLocales: const [Locale('uk', 'UA')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  Finder tab(String label) =>
      find.descendant(of: find.byType(AppTabBar), matching: find.text(label));

  testWidgets('вкладки адміністратора за макетом і перемикання', (tester) async {
    await pumpShell(tester);
    for (final label in ['Головна', 'Користувачі', 'Студенти', 'Профіль', 'Ще']) {
      expect(tab(label), findsOneWidget, reason: label);
    }
    expect(tab('Розклад'), findsNothing);
    expect(find.text('Адміністратор системи'), findsOneWidget);
    expect(find.text('Акаунтів у системі'), findsOneWidget);
    expect(find.text('Групи без куратора'), findsOneWidget);

    await tester.tap(tab('Користувачі'));
    await tester.pumpAndSettle();
    expect(find.text('5 акаунтів'), findsOneWidget);
    expect(find.byType(UserRow), findsNWidgets(5));

    // Фільтр «Деактивовані».
    await tester.ensureVisible(find.text('Деактивовані'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Деактивовані'));
    await tester.pumpAndSettle();
    expect(find.byType(UserRow), findsOneWidget);
    expect(find.text('Олійник Тарас Петрович'), findsOneWidget);

    await tester.tap(tab('Студенти'));
    await tester.pumpAndSettle();
    expect(find.text('Коваль Олена Вікторівна'), findsOneWidget);

    // Розклад — у «Ще» (розділ «Загальне»); вкладка «Ще» лишається активною.
    await tester.tap(tab('Ще'));
    await tester.pumpAndSettle();
    expect(find.text('Загальне'), findsOneWidget);
    expect(find.text('Управління'), findsOneWidget);
    expect(find.text('Для викладачів'), findsOneWidget); // «Журнал групи»
    expect(find.text('Журнал заняття'), findsNothing); // без картки викладача
    await tester.tap(find.text('Розклад занять'));
    await tester.pumpAndSettle();
    expect(find.text('Оберіть групу'), findsWidgets);
  });

  testWidgets('пошук у списку користувачів', (tester) async {
    await pumpShell(tester, initial: Routes.users);
    await tester.enterText(find.byType(TextField), 'коваль');
    await tester.pumpAndSettle();
    expect(find.byType(UserRow), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'нікого такого');
    await tester.pumpAndSettle();
    expect(find.text('Нікого не знайдено'), findsOneWidget);
  });

  testWidgets('картка: підтвердження → дія → оновлення', (tester) async {
    final repo = FakeAdminRepository();
    await pumpShell(
      tester,
      overrides: fakeOverrides(user: testAdmin, admin: repo),
      initial: Routes.users,
    );
    await tester.tap(find.text('Коваль Олена Вікторівна'));
    await tester.pumpAndSettle();
    expect(find.text('Користувач'), findsOneWidget);
    expect(find.text('Активний'), findsOneWidget);
    expect(find.text('КН-21'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Деактивувати акаунт'), 200);
    await tester.tap(find.text('Деактивувати акаунт'));
    await tester.pumpAndSettle();
    expect(find.text('Деактивувати акаунт?'), findsOneWidget);
    expect(find.textContaining('Коваль Олена Вікторівна'), findsWidgets);

    // Скасування — нічого не викликається.
    await tester.tap(find.text('Скасувати'));
    await tester.pumpAndSettle();
    expect(repo.calls, isEmpty);

    await tester.tap(find.text('Деактивувати акаунт'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Деактивувати'));
    await tester.pumpAndSettle();
    expect(repo.calls, ['deactivate:u-koval']);
    expect(find.text('Акаунт «Коваль Олена Вікторівна» деактивовано'), findsOneWidget);
    expect(find.text('Деактивований'), findsOneWidget);
    expect(find.text('Активувати акаунт'), findsOneWidget);
  });

  testWidgets('власну картку адміністратор не може деактивувати', (tester) async {
    await pumpShell(tester, initial: Routes.user('u-tkachuk'));
    await tester.scrollUntilVisible(find.text('Скинути пароль'), 200);
    expect(find.text('Деактивувати акаунт'), findsNothing);
    // 2FA вимкнено — дії «Вимкнути 2FA» немає.
    expect(find.text('Вимкнути 2FA'), findsNothing);
  });

  testWidgets('головна адміністратора в темній темі', (tester) async {
    await pumpShell(tester, themeMode: ThemeMode.dark);
    expect(find.text('Акаунти за ролями'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
