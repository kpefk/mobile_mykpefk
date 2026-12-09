import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_mykpefk/app/router.dart';
import 'package:mobile_mykpefk/app/routes.dart';
import 'package:mobile_mykpefk/core/api/api_exception.dart';
import 'package:mobile_mykpefk/features/electives/domain/elective.dart';

import '../../support/fakes.dart';
import '../../support/pump.dart';
import '../../support/student_fixtures.dart';

void main() {
  setUpAll(() => initializeDateFormatting('uk'));

  group('модель (ElectiveBlockSeason, StudentElectiveSelection)', () {
    final seasons = [for (final s in electiveBlocksJson()) ElectiveSeason.fromJson(s)];
    final selections = [
      for (final s in electiveSelectionsJson()) ElectiveSelection.fromJson(s),
    ];

    test('розбір: статус, семестр блоку, ЄКТС-рядок Decimal', () {
      final open = seasons.first;
      expect(open.status, CatalogStatus.open);
      expect(open.semesterNumber, 4);
      final design = open.offerings.first.component;
      // Береться term 4-го семестру блоку, а не перший у списку.
      expect(design.ects, 3);
      expect(design.meta, '3 ЄКТС · 90 год · Залік');
      expect(open.offerings.last.isHigherEd, isTrue);
      expect(seasons.last.offerings.single.component.ects, 3.5);
      expect(selections.single.status, SelectionStatus.pending);
    });

    test('що можна зробити з блоком', () {
      final views = ElectiveBlockView.combine(seasons, selections);
      expect(views[0].selection!.componentName, 'Вебдизайн');
      expect(views[0].canChange, isTrue);
      expect(views[0].canPick, isFalse);
      expect(views[1].selection, isNull);
      expect(views[1].canPick, isFalse); // CLOSED

      final late = ElectiveSeason.fromJson({
        ...electiveBlocksJson().first,
        'catalogStatus': 'LATE',
      });
      expect(ElectiveBlockView(late, null).canPick, isTrue);
      // У LATE скасувати не можна — отже й змінити.
      expect(ElectiveBlockView(late, selections.single).canChange, isFalse);
      final assigned = ElectiveSelection.fromJson({
        ...electiveSelectionsJson().single,
        'method': 'ASSIGNED',
      });
      expect(ElectiveBlockView(seasons.first, assigned).canChange, isFalse);
    });
  });

  group('екран', () {
    Future<GoRouter> pump(WidgetTester tester, FakeElectivesRepository repo) =>
        pumpRoutes(
          tester,
          routes: [mainShellRoute(), ...officeRoutes()],
          initial: Routes.electives,
          overrides: fakeOverrides(electives: repo),
        );

    testWidgets('зміна вибору: скасування й новий вибір', (tester) async {
      final repo = FakeElectivesRepository();
      await pump(tester, repo);
      expect(find.textContaining('Ваш вибір: «Вебдизайн»'), findsOneWidget);
      expect(find.text('Блок вільного вибору 3 семестр'), findsOneWidget);

      // ВК вищої освіти не натискається.
      await tester.tap(find.text('Машинне навчання'));
      await tester.pumpAndSettle();
      expect(find.text('Змінити вибір?'), findsNothing);

      await tester.tap(find.text('Мобільна розробка'));
      await tester.pumpAndSettle();
      expect(find.text('Змінити вибір?'), findsOneWidget);
      await tester.tap(find.text('Змінити'));
      await tester.pumpAndSettle();
      expect(repo.calls, ['cancel:sel-1', 'select:season-open:cc-mobile']);
      expect(find.textContaining('Вибір збережено'), findsOneWidget);
    });

    testWidgets('закритий блок не дає обрати', (tester) async {
      final repo = FakeElectivesRepository();
      await pump(tester, repo);
      await tester.scrollUntilVisible(find.text('Історія мистецтв'), 200);
      await tester.tap(find.text('Історія мистецтв'));
      await tester.pumpAndSettle();
      expect(find.text('Обрати дисципліну?'), findsNothing);
      expect(repo.calls, isEmpty);
    });

    testWidgets('помилка після скасування пояснюється', (tester) async {
      final repo = FakeElectivesRepository(
        selectError: const ApiException('Вікно вибору ВК зараз закрите.'),
      );
      await pump(tester, repo);
      await tester.tap(find.text('Мобільна розробка'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Змінити'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Попередній вибір скасовано, але новий не збережено'),
        findsOneWidget,
      );
    });

    testWidgets('наступний рік без каталогу — порожній стан', (tester) async {
      await pump(tester, FakeElectivesRepository());
      await tester.tap(find.text('2027–2028'));
      await tester.pumpAndSettle();
      expect(find.text('Блоків вибору немає'), findsOneWidget);
    });
  });
}
