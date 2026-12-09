import 'lesson_session.dart';

/// Лічильники під шапкою заняття (`Tally` у макеті).
class JournalTally {
  const JournalTally({
    this.present = 0,
    this.late = 0,
    this.excused = 0,
    this.absent = 0,
  });

  final int present;
  final int late;
  final int excused;
  final int absent;
}

/// Редагування сторінки журналу: [baseline] — останній збережений на сервері
/// стан, [rows]/[topic] — чернетка. Незмінний; кожна дія повертає новий об'єкт.
class JournalDraft {
  JournalDraft._(this.baseline, this.rows, this.topic);

  factory JournalDraft.fromSession(LessonSession session) =>
      JournalDraft._(session, session.rows, session.topic ?? '');

  final LessonSession baseline;
  final List<JournalRow> rows;
  final String topic;

  int get gradeMax => baseline.gradeMax;

  bool get topicChanged => topic.trim() != (baseline.topic ?? '').trim();

  bool get recordsChanged {
    final before = {for (final r in baseline.rows) r.studentId: r};
    for (final r in rows) {
      final b = before[r.studentId];
      if (b == null || b.status != r.status || b.grade != r.grade) return true;
    }
    return false;
  }

  /// Є незбережені зміни.
  bool get dirty => topicChanged || recordsChanged;

  JournalTally get tally {
    var present = 0, late = 0, excused = 0, absent = 0;
    for (final r in rows) {
      switch (r.status) {
        case AttendanceStatus.present:
          present++;
        case AttendanceStatus.late:
          late++;
        case AttendanceStatus.excused:
          excused++;
        case AttendanceStatus.absent:
          absent++;
      }
    }
    return JournalTally(
      present: present,
      late: late,
      excused: excused,
      absent: absent,
    );
  }

  JournalDraft _withRows(List<JournalRow> next) =>
      JournalDraft._(baseline, next, topic);

  JournalDraft _update(String studentId, JournalRow Function(JournalRow) f) =>
      _withRows([for (final r in rows) r.studentId == studentId ? f(r) : r]);

  /// Статус студента. Для пропуску оцінка знімається (за заняття, на якому
  /// студента не було, оцінку не ставлять).
  JournalDraft setStatus(String studentId, AttendanceStatus status) => _update(
    studentId,
    (r) =>
        r.copyWith(status: status, grade: status.isAbsence ? () => null : null),
  );

  /// Наступний статус по колу: присутній → запізнився → поважна → відсутній.
  static AttendanceStatus nextStatus(AttendanceStatus s) => switch (s) {
    AttendanceStatus.present => AttendanceStatus.late,
    AttendanceStatus.late => AttendanceStatus.excused,
    AttendanceStatus.excused => AttendanceStatus.absent,
    AttendanceStatus.absent => AttendanceStatus.present,
  };

  JournalDraft cycleStatus(String studentId) {
    final row = rows.firstWhere((r) => r.studentId == studentId);
    return setStatus(studentId, nextStatus(row.status));
  }

  /// Оцінка [gradeMin]…[gradeMax] або `null` (зняти). Інші значення й оцінка
  /// для відсутнього відхиляються ([ArgumentError]) — як валідація бекенду.
  JournalDraft setGrade(String studentId, int? grade) {
    if (grade != null && (grade < gradeMin || grade > gradeMax)) {
      throw ArgumentError.value(
        grade,
        'grade',
        'Оцінка — від $gradeMin до $gradeMax балів.',
      );
    }
    final row = rows.firstWhere((r) => r.studentId == studentId);
    if (grade != null && row.status.isAbsence) {
      throw ArgumentError.value(grade, 'grade', 'Студента немає на занятті.');
    }
    return _update(studentId, (r) => r.copyWith(grade: () => grade));
  }

  /// «Усі присутні»: усі відсутні без поважної причини стають присутніми.
  JournalDraft markAllPresent() => _withRows([
    for (final r in rows)
      r.status == AttendanceStatus.absent
          ? r.copyWith(status: AttendanceStatus.present)
          : r,
  ]);

  JournalDraft setTopic(String value) => JournalDraft._(baseline, rows, value);

  /// Тіло `PUT /attendance/sessions/:id/records`.
  Map<String, dynamic> recordsBody() => {
    'records': [for (final r in rows) r.toRecordJson()],
  };

  /// Чернетка вважається збереженою: новий [baseline] із її значеннями
  /// (оптимістичне оновлення перед відповіддю сервера).
  JournalDraft markSaved() => JournalDraft._(
    LessonSession(
      id: baseline.id,
      date: baseline.date,
      groupId: baseline.groupId,
      groupName: baseline.groupName,
      subjectName: baseline.subjectName,
      slotNumber: baseline.slotNumber,
      startTime: baseline.startTime,
      endTime: baseline.endTime,
      lessonType: baseline.lessonType,
      subgroupNumber: baseline.subgroupNumber,
      topic: topic.trim().isEmpty ? null : topic.trim(),
      canEdit: baseline.canEdit,
      canCarryOver: baseline.canCarryOver,
      gradeMax: baseline.gradeMax,
      rows: rows,
    ),
    rows,
    topic,
  );

  /// Відкат після помилки збереження: повертаємо попередній [baseline],
  /// чернетку лишаємо — зміни знову «незбережені» і їх можна повторити.
  JournalDraft rollbackTo(LessonSession previousBaseline) =>
      JournalDraft._(previousBaseline, rows, topic);
}
