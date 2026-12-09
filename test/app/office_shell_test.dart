import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_mykpefk/app/router.dart';
import 'package:mobile_mykpefk/app/routes.dart';
import 'package:mobile_mykpefk/core/widgets/app_tab_bar.dart';
import 'package:mobile_mykpefk/core/widgets/entity_row.dart';
import 'package:mobile_mykpefk/core/widgets/lesson_card.dart';
import 'package:mobile_mykpefk/features/auth/domain/app_user.dart';

import '../support/fakes.dart';
import '../support/pump.dart';

const _director = AppUser(
  id: 'u-dir',
  email: 'dir@kpefk.com.ua',
  role: UserRole.director,
  fullName: 'Петренко Ольга Іванівна',
);
const _dispatcher = AppUser(
  id: 'u-disp',
  email: 'disp@kpefk.com.ua',
  role: UserRole.scheduleDispatcher,
);

void main() {
  setUpAll(() => initializeDateFormatting('uk'));

  Future<GoRouter> pump(
    WidgetTester tester, {
    AppUser user = _director,
    String initial = Routes.home,
    FakeTimetableRepository? timetable,
  }) => pumpRoutes(
    tester,
    routes: [mainShellRoute(), ...officeRoutes()],
    initial: initial,
    overrides: fakeOverrides(user: user, timetable: timetable),
  );

  Finder tab(String label) =>
      find.descendant(of: find.byType(AppTabBar), matching: find.text(label));

  testWidgets('керівництво: вкладки, головна з показниками груп', (tester) async {
    await pump(tester);
    for (final label in ['Головна', 'Розклад', 'Студенти', 'Профіль']) {
      expect(tab(label), findsOneWidget, reason: label);
    }
    expect(tab('Користувачі'), findsNothing);
    expect(find.text('Активних груп'), findsOneWidget);
    expect(find.text('1 без куратора'), findsOneWidget);
    expect(find.textContaining('Директор'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('За дисциплінами'), 200);
    await tester.tap(find.text('За дисциплінами'));
    await tester.pumpAndSettle();
    expect(find.text('Вища математика'), findsOneWidget);
    // Економіка — 6-й семестр (весняний), прихована у 1-му.
    expect(find.text('Економіка'), findsNothing);

    await tester.tap(find.text('Вища математика'));
    await tester.pumpAndSettle();
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('Ткач Іван Петрович'), findsOneWidget);
    expect(find.textContaining('н/п 2'), findsOneWidget);
  });

  testWidgets('диспетчер: лише головна, розклад і профіль', (tester) async {
    await pump(tester, user: _dispatcher);
    expect(tab('Студенти'), findsNothing);
    expect(tab('Розклад'), findsOneWidget);
    expect(find.text('Відвідуваність'), findsNothing);
    expect(find.text('Кабінети'), findsOneWidget);
  });

  testWidgets('розклад: група → пари вівторка, викладач → групи', (tester) async {
    final repo = FakeTimetableRepository();
    await pump(tester, initial: Routes.schedule, timetable: repo);
    await tester.tap(find.text('Оберіть групу').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('КН-21'));
    await tester.pumpAndSettle();
    expect(repo.calls, ['group:g-kn21:2026-2027:3']);
    // 8 грудня 2026 — вівторок.
    expect(find.text('Вівторок'), findsOneWidget);
    expect(find.byType(LessonCard), findsNWidgets(3));
    expect(find.text('08:30'), findsOneWidget);
    expect(find.text('Непарні тижні'), findsOneWidget);

    await tester.tap(find.text('Чт'));
    await tester.pumpAndSettle();
    expect(find.text('Фізкультура'), findsOneWidget);

    await tester.tap(find.text('Викладач'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Оберіть викладача').first);
    await tester.pumpAndSettle();
    expect(find.text('Звільнений Петро'), findsNothing);
    await tester.tap(find.text('Мельник Андрій Степанович'));
    await tester.pumpAndSettle();
    expect(repo.calls.last, 'teacher:t-melnyk:2026-2027:1');
    expect(find.text('Занять немає'), findsOneWidget);
    await tester.tap(find.text('Вт'));
    await tester.pumpAndSettle();
    expect(find.text('Група КН-21'), findsOneWidget);
  });

  testWidgets('студенти: пошук, фільтр і картка', (tester) async {
    await pump(tester, initial: Routes.adminStudents);
    expect(find.byType(EntityRow), findsNWidgets(2));
    await tester.ensureVisible(find.text('Не навчаються'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Не навчаються'));
    await tester.pumpAndSettle();
    expect(find.text('Шевчук Марія Іванівна'), findsOneWidget);
    await tester.ensureVisible(find.text('Навчаються'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Навчаються'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ткач');
    await tester.pumpAndSettle();
    expect(find.byType(EntityRow), findsOneWidget);
    await tester.tap(find.text('Ткач Іван Петрович'));
    await tester.pumpAndSettle();
    expect(find.text('Студент'), findsOneWidget);
    expect(find.text('121 Інженерія програмного забезпечення'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Немає'), 200);
    expect(find.text('Немає'), findsOneWidget);
  });

  testWidgets('групи без куратора → картка з відвідуваністю', (tester) async {
    await pump(tester, user: testAdmin, initial: Routes.groupsFiltered('noCurator'));
    expect(find.byType(EntityRow), findsOneWidget);
    expect(find.text('ЕК-31'), findsOneWidget);
    await tester.tap(find.text('Активні'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('КН-21'));
    await tester.pumpAndSettle();
    expect(find.text('Група КН-21'), findsOneWidget);
    expect(find.text('Мельник Андрій Степанович'), findsOneWidget);
    expect(find.text('Студенти з ризиком'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Без акаунта'), 200);
    expect(find.text('Ткач Іван Петрович'), findsWidgets);
  });

  testWidgets('диспетчер у картці групи не бачить відвідуваності', (tester) async {
    await pump(tester, user: _dispatcher, initial: Routes.groupCard('g-kn21'));
    expect(find.text('Склад групи'), findsOneWidget);
    expect(find.text('Студенти з ризиком'), findsNothing);
  });

  testWidgets('кабінети: список і картка', (tester) async {
    await pump(tester, user: testAdmin, initial: Routes.classrooms);
    expect(find.byType(EntityRow), findsNWidgets(2));
    await tester.enterText(find.byType(TextField), 'істор');
    await tester.pumpAndSettle();
    expect(find.byType(EntityRow), findsOneWidget);
    await tester.tap(find.byType(EntityRow));
    await tester.pumpAndSettle();
    expect(find.text('Ауд. №6а'), findsOneWidget);
    expect(find.text('Не призначено'), findsOneWidget);
    expect(find.text('Паспорт кабінету ще не завантажено.'), findsOneWidget);
  });

  testWidgets('викладач: мій кабінет і навантаження', (tester) async {
    await pump(tester, user: testTeacher, initial: Routes.myClassroom);
    expect(find.text('Мій кабінет'), findsOneWidget);
    expect(find.text('Лабораторія програмування'), findsWidgets);
    expect(find.text("Комп'ютерний клас"), findsOneWidget);

    await pump(tester, user: testTeacher, initial: Routes.teacherLoad);
    expect(find.text('754,5'), findsWidgets);
    expect(find.text('105%'), findsOneWidget);
    expect(find.textContaining('перевищує ліміт'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Вища математика'), 200);
    expect(find.textContaining('Інше 4,5'), findsOneWidget);
  });
}
