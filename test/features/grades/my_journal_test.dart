import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mykpefk/features/attendance/domain/attendance_summary.dart';
import 'package:mobile_mykpefk/features/grades/domain/my_journal.dart';
import 'package:mobile_mykpefk/features/surveys/data/surveys_repository.dart';

import '../../support/fixtures.dart';

void main() {
  final journal = MyJournal.fromJson(myJournalJson());

  test('розбирає відповідь /attendance/my-journal', () {
    expect(journal.academicYear, '2026-2027');
    expect(journal.groupName, 'КН-21');
    expect(journal.disciplines, hasLength(3));

    final math = journal.disciplines.first;
    expect(math.gradeScale, GradeScale.twelvePoint);
    expect(math.controlForm, ControlForm.exam);
    expect(math.term, 1);
    expect(math.lessons, hasLength(2));
    expect(math.lessons[1].status, AttendanceStatus.absent);
    expect(math.lessons[1].madeUp, isTrue);
    expect(math.sheets.single.controlDate, DateTime(2026, 12, 1));
    expect(math.result!.nationalGrade, NationalGrade.good);
    expect(math.stats.averageGrade, 11.0);
  });

  test('значення оцінки: підсумок, поточний бал або прочерк', () {
    expect(journal.disciplines[0].displayValue, '11');
    expect(journal.disciplines[1].displayValue, '—');
    expect(journal.disciplines[2].displayValue, '9.7');
    expect(journal.disciplines[2].hasFinal, isFalse);
  });

  test('семестри навчального року', () {
    expect(journal.forTerm(1), hasLength(2));
    expect(journal.forTerm(2).single.subjectName, 'Програмування');
    expect(journal.forTerm(null), hasLength(3));
  });

  test('середній бал не змішує шкали', () {
    final avg = GradeAverage.of(journal.disciplines)!;
    expect(avg.value, 11);
    expect(avg.count, 1);
    expect(avg.scale, GradeScale.twelvePoint);
    expect(GradeAverage.of(const []), isNull);
  });

  test('відвідуваність семестру з stats', () {
    final summary = AttendanceSummary.of(journal.forTerm(1));
    // Математика 1/2, фізкультура 6/10 → 7/12.
    expect(summary.percent, 58);
    expect(summary.missed, 5);
    expect(summary.atRisk, isTrue);
    expect(summary.disciplines.first.subjectName, 'Вища математика');
    expect(summary.disciplines.first.percent, 50);
    expect(AttendanceSummary.of(journal.forTerm(2)).percent, isNull);
  });

  test('непройдені опитування з /surveys/my', () {
    expect(SurveysRepository.countPending(surveysJson), 1);
  });
}
