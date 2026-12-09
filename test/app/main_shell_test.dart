import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_mykpefk/app/router.dart';
import 'package:mobile_mykpefk/app/routes.dart';
import 'package:mobile_mykpefk/app/theme_mode.dart';
import 'package:mobile_mykpefk/core/theme/app_theme.dart';
import 'package:mobile_mykpefk/core/widgets/app_tab_bar.dart';
import 'package:mobile_mykpefk/core/widgets/lesson_card.dart';
import 'package:mobile_mykpefk/features/attendance/presentation/attendance_screen.dart';
import 'package:mobile_mykpefk/features/schedule/data/schedule_repository.dart';

import '../support/fakes.dart';

void main() {
  setUpAll(() => initializeDateFormatting('uk'));

  Future<void> pumpShell(
    WidgetTester tester, {
    List<Override>? overrides,
    ThemeMode? themeMode,
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: Routes.home,
      routes: [
        mainShellRoute(),
        GoRoute(
          path: Routes.attendance,
          builder: (context, state) => const AttendanceScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides ?? fakeOverrides(),
        child: Consumer(
          builder: (context, ref, _) => MaterialApp.router(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode ?? ref.watch(themeModeProvider),
            locale: const Locale('uk', 'UA'),
            supportedLocales: const [Locale('uk', 'UA')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder tab(String label) => find.descendant(
    of: find.byType(AppTabBar),
    matching: find.text(label),
  );

  testWidgets('вкладки студента за макетом і перемикання між ними', (
    tester,
  ) async {
    await pumpShell(tester);

    for (final label in ['Головна', 'Розклад', 'Оцінки', 'Профіль']) {
      expect(tab(label), findsOneWidget, reason: label);
    }

    // Головна: привітання, наступна пара (йде зараз), показники.
    expect(find.text('Вітаємо, Олено!'), findsOneWidget);
    expect(find.text('Вівторок, 8 грудня'), findsOneWidget);
    expect(find.text('Вища математика'), findsWidgets);
    final now = tester.widget<LessonCard>(find.byType(LessonCard).first);
    expect(now.state, LessonCardState.now);
    expect(find.text('Опитувань пройти'), findsOneWidget);

    await tester.tap(tab('Розклад'));
    await tester.pumpAndSettle();
    expect(find.text('Грудень 2026'), findsOneWidget);
    // 4 пари в розкладі, одна скасована — у лічильнику 3.
    expect(find.text('3 пари'), findsOneWidget);
    expect(find.text('Скасовано'), findsOneWidget);
    expect(find.text('Інша аудиторія'), findsOneWidget);

    await tester.tap(tab('Оцінки'));
    await tester.pumpAndSettle();
    expect(find.text('Залікова книжка'), findsOneWidget);
    expect(find.text('Навчальний рік 2026–2027'), findsOneWidget);

    // Перемикач семестрів: у 2-му — лише «Програмування».
    await tester.tap(find.text('2 семестр'));
    await tester.pumpAndSettle();
    expect(find.text('Програмування'), findsOneWidget);
    expect(find.text('Фізична культура'), findsNothing);

    await tester.tap(tab('Профіль'));
    await tester.pumpAndSettle();
    expect(find.text('Коваль Олена Вікторівна'), findsOneWidget);
    expect(find.text('Студент'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('2FA увімкнено'), 200);
    expect(find.text('2FA увімкнено'), findsOneWidget);

    // Стан вкладки зберігається: повертаємось на «Оцінки» — там 2-й семестр.
    await tester.tap(tab('Оцінки'));
    await tester.pumpAndSettle();
    expect(find.text('Фізична культура'), findsNothing);
  });

  testWidgets('тема з профілю перемикається на темну', (tester) async {
    await pumpShell(tester);
    await tester.tap(tab('Профіль'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Темна'));
    await tester.pumpAndSettle();
    final context = tester.element(find.text('Тема оформлення'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(tester.takeException(), isNull);
  });

  testWidgets('без /schedule/me на сервері — зрозуміле повідомлення', (
    tester,
  ) async {
    await pumpShell(
      tester,
      overrides: fakeOverrides(
        scheduleError: const ScheduleUnavailableException(),
      ),
    );
    expect(
      find.textContaining('сервер ще не підтримує мобільний розклад'),
      findsOneWidget,
    );
    // Решта головної працює.
    expect(find.text('Середній бал'), findsOneWidget);

    await tester.tap(tab('Розклад'));
    await tester.pumpAndSettle();
    expect(find.text('Не вдалося завантажити'), findsOneWidget);
    expect(find.text('Спробувати ще раз'), findsOneWidget);
  });

  testWidgets('вихід із профілю викликає logout', (tester) async {
    final session = FakeSession(testStudent);
    await pumpShell(tester, overrides: fakeOverrides(session: session));
    await tester.tap(tab('Профіль'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Вийти з акаунта'), 200);
    await tester.tap(find.text('Вийти з акаунта'));
    // Далі маршрутизатор застосунку переводить на вхід; тут роутер тестовий,
    // тож індикатор виходу лишається — не чекаємо pumpAndSettle.
    await tester.pump();
    expect(session.logouts, 1);
  });

  testWidgets('головна в темній темі рендериться без помилок', (tester) async {
    await pumpShell(tester, themeMode: ThemeMode.dark);
    expect(find.text('Вітаємо, Олено!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
