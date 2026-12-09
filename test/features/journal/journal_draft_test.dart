import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mykpefk/features/journal/domain/journal_draft.dart';
import 'package:mobile_mykpefk/features/journal/domain/lesson_session.dart';

import '../../support/teacher_fixtures.dart';

void main() {
  final session = LessonSession.fromJson(lessonSessionJson());

  test('розбирає LessonSessionDto і LessonSlotDto', () {
    expect(session.id, 's-prog');
    expect(session.gradeMax, 5);
    expect(session.subgroupNumber, 1);
    expect(session.canEdit, isTrue);
    expect(session.rows, hasLength(3));
    expect(session.rows[0].status, AttendanceStatus.present);
    expect(session.rows[0].comment, 'Відповідала біля дошки');
    expect(session.rows[2].status, AttendanceStatus.excused);
    expect(session.rows[2].madeUp, isTrue);

    final slots = [
      for (final l in teacherLessonsJson)
        LessonSlot.fromJson(Map<String, dynamic>.from(l as Map)),
    ];
    expect(slots.first.hasSession, isTrue);
    expect(slots.last.subgroupNumber, 1);
    expect(slots.last.sessionId, isNull);
  });

  test('невідомий статус рядка — ABSENT, як типово в бекенді', () {
    final row = JournalRow.fromJson({
      'studentId': 'x',
      'fullName': 'X',
      'status': 'WHATEVER',
    });
    expect(row.status, AttendanceStatus.absent);
  });

  group('чернетка', () {
    late JournalDraft draft;
    setUp(() => draft = JournalDraft.fromSession(session));

    test('спочатку без змін, лічильники за статусами', () {
      expect(draft.dirty, isFalse);
      final t = draft.tally;
      expect([t.present, t.late, t.excused, t.absent], [1, 0, 1, 1]);
    });

    test('статус по колу; пропуск знімає оцінку', () {
      final d = draft.cycleStatus('st-1'); // present → late
      expect(d.rows[0].status, AttendanceStatus.late);
      expect(d.rows[0].grade, 5);
      expect(d.dirty, isTrue);

      final absent = draft.setStatus('st-1', AttendanceStatus.absent);
      expect(absent.rows[0].grade, isNull);
      expect(
        JournalDraft.nextStatus(AttendanceStatus.absent),
        AttendanceStatus.present,
      );
    });

    test('оцінка в межах шкали дисципліни й не для відсутніх', () {
      expect(draft.setGrade('st-1', 4).rows[0].grade, 4);
      expect(draft.setGrade('st-1', null).rows[0].grade, isNull);
      expect(() => draft.setGrade('st-1', 6), throwsArgumentError);
      expect(() => draft.setGrade('st-1', 0), throwsArgumentError);
      expect(() => draft.setGrade('st-2', 4), throwsArgumentError);
    });

    test('«Усі присутні» не чіпає поважну причину', () {
      final d = draft.markAllPresent();
      expect(d.rows[1].status, AttendanceStatus.present);
      expect(d.rows[2].status, AttendanceStatus.excused);
    });

    test('повернення до вихідного стану — знову без змін', () {
      final d = draft
          .setStatus('st-2', AttendanceStatus.present)
          .setStatus('st-2', AttendanceStatus.absent);
      expect(d.dirty, isFalse);
      expect(draft.setTopic('  ').dirty, isFalse);
      expect(draft.setTopic('Масиви').topicChanged, isTrue);
    });

    test('тіло SaveRecordsDto зберігає коментар і не передає madeUp', () {
      final body = draft.setGrade('st-1', 4).recordsBody();
      final records = body['records'] as List;
      expect(records, hasLength(3));
      expect(records.first, {
        'studentId': 'st-1',
        'status': 'PRESENT',
        'grade': 4,
        'comment': 'Відповідала біля дошки',
      });
      expect((records[2] as Map).containsKey('madeUp'), isFalse);
    });

    test('оптимістичне збереження й відкат', () {
      final edited = draft.setStatus('st-2', AttendanceStatus.late);
      final saved = edited.markSaved();
      expect(saved.dirty, isFalse);
      expect(saved.rows[1].status, AttendanceStatus.late);

      final rolledBack = saved.rollbackTo(session);
      expect(rolledBack.dirty, isTrue);
      expect(rolledBack.rows[1].status, AttendanceStatus.late);
    });
  });
}
