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
import 'package:mobile_mykpefk/core/widgets/attendance_mark.dart';
import 'package:mobile_mykpefk/core/widgets/lesson_card.dart';

import '../support/fakes.dart';

void main() {
  setUpAll(() => initializeDateFormatting('uk'));

  Future<GoRouter> pumpShell(
    WidgetTester tester, {
    List<Override>? overrides,
    String initial = Routes.home,
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: initial,
      routes: [mainShellRoute()],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides ?? fakeOverrides(user: testTeacher),
        child: MaterialApp.router(
          theme: AppTheme.light,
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

  testWidgets('вкладки викладача за макетом і перемикання', (tester) async {
    await pumpShell(tester);

    for (final label in ['Головна', 'Розклад', 'Журнал', 'Профіль', 'Ще']) {
      expect(tab(label), findsOneWidget, reason: label);
    }
    expect(tab('Оцінки'), findsNothing);
    expect(tab('Групи'), findsNothing);

    // Головна: привітання в кличному відмінку, група в картці пари.
    expect(find.text('Вітаємо, Андрію!'), findsOneWidget);
    expect(find.text('Викладач · куратор групи КН-21'), findsOneWidget);
    expect(find.text('Група КН-31'), findsOneWidget);
    expect(find.text('Пар сьогодні'), findsOneWidget);

    await tester.tap(tab('Розклад'));
    await tester.pumpAndSettle();
    expect(find.text('Мій розклад'), findsOneWidget);
    expect(find.text('Мельник А. С.'), findsOneWidget);
    expect(find.text('Група КН-22'), findsOneWidget);

    // «Моя група» (куратор) — у «Ще», розділ «Для викладачів».
    await tester.tap(tab('Ще'));
    await tester.pumpAndSettle();
    expect(find.text('Для викладачів'), findsOneWidget);
    expect(find.text('Мій кабінет'), findsOneWidget);
    expect(find.text('Журнал заняття'), findsNothing); // уже вкладка
    await tester.tap(find.text('Моя група'));
    await tester.pumpAndSettle();
    expect(find.text('Група КН-21'), findsOneWidget);
    // Гілка «Моєї групи» підсвічує вкладку «Ще».
    final bar = tester.widget<AppTabBar>(find.byType(AppTabBar));
    expect(bar.items[bar.currentIndex].label, 'Ще');
    expect(find.text('Куратор · 2 курс · 24 студенти'), findsOneWidget);
    expect(find.text('Бондаренко Марія'), findsOneWidget);
    expect(find.text('98%'), findsOneWidget);
  });

  testWidgets('журнал: список занять → сторінка, відмітки, збереження', (
    tester,
  ) async {
    final repo = FakeJournalSessionRepository();
    await pumpShell(
      tester,
      overrides: fakeOverrides(user: testTeacher, journal: repo),
    );
    await tester.tap(tab('Журнал'));
    await tester.pumpAndSettle();
    expect(find.text('1 пара · Бази даних'), findsOneWidget);

    await tester.tap(find.text('2 пара · Програмування'));
    await tester.pumpAndSettle();
    expect(find.text('Програмування · КН-21'), findsOneWidget);
    expect(find.text('Студенти · 3'), findsOneWidget);
    expect(find.text('Зберегти журнал'), findsOneWidget);

    // Гнатюк: «Відсутній» → натискання → «Присутній».
    final marks = find.byType(AttendanceMark);
    expect(
      tester.widget<AttendanceMark>(marks.at(1)).status,
      AttendanceMarkStatus.absent,
    );
    await tester.tap(marks.at(1));
    await tester.pump();
    expect(
      tester.widget<AttendanceMark>(marks.at(1)).status,
      AttendanceMarkStatus.present,
    );

    await tester.tap(find.text('Зберегти журнал'));
    await tester.pumpAndSettle();
    expect(find.text('Журнал збережено'), findsOneWidget);
    expect((repo.lastRecords!['records'] as List)[1]['status'], 'PRESENT');
  });

  testWidgets('незбережені зміни — діалог під час виходу', (tester) async {
    final router = await pumpShell(
      tester,
      initial: Routes.journalLesson(
        '22222222-2222-4222-8222-222222222222',
        DateTime(2026, 12, 8),
      ),
    );
    await tester.tap(find.text('Усі присутні'));
    await tester.pump();

    await tester.tap(find.bySemanticsLabel('Назад'));
    await tester.pumpAndSettle();
    expect(find.text('Незбережені зміни'), findsOneWidget);

    await tester.tap(find.text('Скасувати'));
    await tester.pumpAndSettle();
    expect(find.text('Студенти · 3'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Назад'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Не зберігати'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.journal);
  });

  testWidgets('не куратор — порожній стан «Моя група»', (tester) async {
    await pumpShell(
      tester,
      overrides: fakeOverrides(user: testTeacher, curator: false),
      initial: Routes.group,
    );
    expect(find.text('Ви не куратор групи'), findsOneWidget);
  });

  testWidgets('push /group/attendance відкриває відвідуваність групи', (
    tester,
  ) async {
    await pumpShell(tester, initial: Routes.groupAttendance);
    expect(find.text('Відвідуваність групи'), findsOneWidget);
    expect(find.text('Студенти з ризиком'), findsOneWidget);
    expect(find.text('Захарчук Богдан'), findsOneWidget);
    expect(find.byType(LessonCard), findsNothing);
  });
}
