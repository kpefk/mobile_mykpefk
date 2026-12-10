import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_mykpefk/app/router.dart';
import 'package:mobile_mykpefk/app/routes.dart';
import 'package:mobile_mykpefk/core/widgets/entity_row.dart';
import 'package:mobile_mykpefk/features/students/domain/student_record.dart';
import 'package:mobile_mykpefk/features/students/domain/students_query.dart';

import '../../support/fakes.dart';
import '../../support/pump.dart';

StudentRecord _s(
  String id,
  String name, {
  String? group,
  int? courseId,
  String? form = 'Денна',
  String? speciality = '121 ІПЗ',
  String? level = 'Фаховий молодший бакалавр',
  bool account = false,
  bool dual = false,
  DateTime? begin,
}) => StudentRecord(
  id: id,
  fullName: name,
  groupName: group,
  courseId: courseId,
  courseName: courseId == null ? null : '$courseId курс',
  educationForm: form,
  speciality: speciality,
  educationLevel: level,
  hasAccount: account,
  isDualForm: dual,
  educationBegin: begin,
);

void main() {
  setUpAll(() => initializeDateFormatting('uk'));

  final list = [
    _s(
      '1',
      'Єрмак Ігор',
      group: 'КН-21',
      courseId: 2,
      account: true,
      begin: DateTime(2025, 9),
    ),
    _s(
      '2',
      'Іванчук Ольга',
      group: 'КН-9',
      courseId: 1,
      form: 'Заочна',
      begin: DateTime(2026, 9),
    ),
    _s(
      '3',
      'Бондар Анна',
      group: 'ЕК-31',
      courseId: 3,
      speciality: '076 Підприємництво',
      dual: true,
      begin: DateTime(2024, 9),
    ),
    _s('4', 'Яцюк Петро'),
  ];

  List<String> ids(List<StudentRecord> r) => [for (final s in r) s.id];

  test('JSON: курс, переведення на бюджет', () {
    final r = StudentRecord.fromJson({
      'id': 's',
      'personFIO': 'Тест',
      'courseId': 3,
      'courseName': '3 курс',
      'budgetTransferCategoryName': 'Переведено',
    });
    expect(r.courseId, 3);
    expect(r.budgetTransfer, 'Переведено');
  });

  test('JSON: джерело фінансування (f9d75fd); порожнє — null', () {
    final r = StudentRecord.fromJson({
      'id': 's',
      'personFIO': 'Тест',
      'personEducationPaymentTypeName': 'Кошти державного бюджету',
    });
    expect(r.fundingSource, 'Кошти державного бюджету');
    expect(
      StudentRecord.fromJson({
        'id': 's',
        'personEducationPaymentTypeName': '  ',
      }).fundingSource,
      isNull,
    );
  });

  test('фільтр «Фінансування»: варіанти зі списку, «або» в межах поля', () {
    const budget = 'Кошти державного бюджету';
    const contract = 'Кошти фізичних, юридичних осіб';
    const students = [
      StudentRecord(id: 'b', fullName: 'Бюджет', fundingSource: budget),
      StudentRecord(id: 'c', fullName: 'Контракт', fundingSource: contract),
      StudentRecord(id: 'n', fullName: 'Невідомо'),
    ];

    final options = StudentFilterOptions.from(students);
    expect(options.values[StudentFilterField.funding], [budget, contract]);

    final onlyBudget = StudentFilters.empty.toggle(
      StudentFilterField.funding,
      budget,
    );
    expect(onlyBudget.isSelected(StudentFilterField.funding, budget), isTrue);
    expect(onlyBudget.activeValues, [
      (field: StudentFilterField.funding, value: budget),
    ]);
    expect(
      [
        for (final s in students)
          if (onlyBudget.matches(s)) s.id,
      ],
      ['b'],
    );

    final both = onlyBudget.toggle(StudentFilterField.funding, contract);
    expect(
      [
        for (final s in students)
          if (both.matches(s)) s.id,
      ],
      ['b', 'c'],
    );

    final cleared = both
        .toggle(StudentFilterField.funding, budget)
        .toggle(StudentFilterField.funding, contract);
    expect(cleared.isEmpty, isTrue);
  });

  test('сортування за ПІБ — українська абетка (Є, І після Д, Е)', () {
    expect(ids(queryStudents(list)), ['3', '1', '2', '4']);
    expect(ids(queryStudents(list, sort: StudentSort.nameDesc)), [
      '4',
      '2',
      '1',
      '3',
    ]);
    expect(compareUk('Ґудзь', 'Гаврилюк'), greaterThan(0));
    expect(compareUk('Ґудзь', 'Дяченко'), lessThan(0));
  });

  test('сортування за групою (числа природно) і курсом, порожні — в кінці', () {
    expect(ids(queryStudents(list, sort: StudentSort.group)), [
      '3',
      '2',
      '1',
      '4',
    ]);
    expect(compareGroupNames('КН-9', 'КН-21'), lessThan(0));
    expect(ids(queryStudents(list, sort: StudentSort.course)), [
      '2',
      '1',
      '3',
      '4',
    ]);
    expect(ids(queryStudents(list, sort: StudentSort.newest)), [
      '2',
      '1',
      '3',
      '4',
    ]);
  });

  test('фільтри: «або» в полі, «і» між полями; пошук', () {
    var f = StudentFilters.empty
        .toggle(StudentFilterField.course, '1 курс')
        .toggle(StudentFilterField.course, '2 курс');
    expect(ids(queryStudents(list, filters: f)), ['1', '2']);
    f = f.toggle(StudentFilterField.form, 'Денна');
    expect(ids(queryStudents(list, filters: f)), ['1']);
    expect(f.activeValues.length, 3);

    // Повторне перемикання знімає значення.
    f = f.toggle(StudentFilterField.form, 'Денна');
    expect(f.isSelected(StudentFilterField.form, 'Денна'), isFalse);

    final account = StudentFilters.empty.toggle(
      StudentFilterField.account,
      StudentFilters.accountNo,
    );
    expect(ids(queryStudents(list, filters: account)), ['3', '2', '4']);
    expect(
      account
          .toggle(StudentFilterField.account, StudentFilters.accountNo)
          .hasAccount,
      isNull,
    );

    final dual = StudentFilters.empty.toggle(
      StudentFilterField.feature,
      StudentFeature.dual.label,
    );
    expect(ids(queryStudents(list, filters: dual)), ['3']);

    expect(ids(queryStudents(list, search: 'кн-')), ['1', '2']);
    expect(ids(queryStudents(list, search: 'ЯЦЮК')), ['4']);
  });

  test('варіанти фільтрів: курси за courseId, групи — обраних курсів', () {
    final o = StudentFilterOptions.from(list);
    expect(o[StudentFilterField.course], ['1 курс', '2 курс', '3 курс']);
    expect(o[StudentFilterField.group], ['ЕК-31', 'КН-9', 'КН-21']);
    expect(o[StudentFilterField.form], ['Денна', 'Заочна']);
    final only2 = StudentFilterOptions.from(list, courses: {'2 курс'});
    expect(only2[StudentFilterField.group], ['КН-21']);
  });

  testWidgets(
    'екран: шторка фільтрів, чипи активних, «Скинути все», сортування',
    (tester) async {
      await pumpRoutes(
        tester,
        routes: [mainShellRoute()],
        initial: Routes.adminStudents,
        overrides: fakeOverrides(user: testAdmin),
      );
      await tester.ensureVisible(find.text('Усі'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Усі'));
      await tester.pumpAndSettle();
      expect(find.byType(EntityRow), findsNWidgets(3));

      await tester.tap(find.text('Фільтри'));
      await tester.pumpAndSettle();
      expect(find.text('Курс'), findsOneWidget);
      expect(find.text('Показати 3'), findsOneWidget);
      final sheetList = find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('З акаунтом'),
        200,
        scrollable: sheetList,
      );
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Без акаунта'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Показати 2'), findsOneWidget);
      await tester.tap(find.text('Показати 2'));
      await tester.pumpAndSettle();

      expect(find.text('Фільтри · 1'), findsOneWidget);
      expect(find.byType(EntityRow), findsNWidgets(2));
      expect(find.text('Коваль Олена Вікторівна'), findsNothing);
      expect(find.text('Знайдено: 2'), findsOneWidget);

      // Сортування Я–А: Шевчук перед Ткачем.
      await tester.tap(find.text('ПІБ А–Я'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ПІБ Я–А').last);
      await tester.pumpAndSettle();
      final names = [
        for (final r in tester.widgetList<EntityRow>(find.byType(EntityRow)))
          r.title,
      ];
      expect(names, ['Шевчук Марія Іванівна', 'Ткач Іван Петрович']);

      await tester.tap(find.text('Скинути все'));
      await tester.pumpAndSettle();
      expect(find.text('Фільтри'), findsOneWidget);
      expect(find.byType(EntityRow), findsNWidgets(3));
    },
  );
}
