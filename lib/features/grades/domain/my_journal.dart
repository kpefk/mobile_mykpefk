/// «Мої оцінки» студента — `GET /attendance/my-journal?academicYear=YYYY-YYYY`
/// (`src/attendance/dto/my-journal.dto.ts`). Один запит дає і оцінки, і
/// відвідуваність по дисциплінах.
library;

import '../../../core/utils/academic_calendar.dart';

/// `GradeScale`.
enum GradeScale {
  twelvePoint,
  fivePoint;

  static GradeScale fromApi(Object? v) =>
      v == 'FIVE_POINT' ? fivePoint : twelvePoint;
}

/// `TermControlForm`.
enum ControlForm {
  exam('Екзамен'),
  credit('Залік'),
  gradedCredit('Диференційований залік');

  const ControlForm(this.label);

  final String label;

  static ControlForm? fromApi(Object? v) => switch (v) {
    'EXAM' => exam,
    'CREDIT' => credit,
    'GRADED_CREDIT' => gradedCredit,
    _ => null,
  };
}

/// `NationalGrade`.
enum NationalGrade {
  excellent('Відмінно', 'Відм.'),
  good('Добре', 'Добре'),
  satisfactory('Задовільно', 'Задов.'),
  unsatisfactory('Незадовільно', 'Незад.'),
  passed('Зараховано', 'Зар.'),
  notPassed('Не зараховано', 'Незар.');

  const NationalGrade(this.label, this.short);

  final String label;
  final String short;

  static NationalGrade? fromApi(Object? v) => switch (v) {
    'EXCELLENT' => excellent,
    'GOOD' => good,
    'SATISFACTORY' => satisfactory,
    'UNSATISFACTORY' => unsatisfactory,
    'PASSED' => passed,
    'NOT_PASSED' => notPassed,
    _ => null,
  };
}

/// `AttendanceStatus`.
enum AttendanceStatus {
  present,
  late,
  absent,
  excused;

  static AttendanceStatus? fromApi(Object? v) => switch (v) {
    'PRESENT' => present,
    'LATE' => late,
    'ABSENT' => absent,
    'EXCUSED' => excused,
    _ => null,
  };
}

class JournalLesson {
  const JournalLesson({
    required this.date,
    this.lessonType,
    this.topic,
    this.status,
    this.grade,
    this.madeUp = false,
  });

  factory JournalLesson.fromJson(Map<String, dynamic> json) => JournalLesson(
    date: DateTime.parse(json['date'] as String),
    lessonType: json['lessonType'] as String?,
    topic: json['topic'] as String?,
    status: AttendanceStatus.fromApi(json['status']),
    grade: (json['grade'] as num?)?.toInt(),
    madeUp: json['madeUp'] == true,
  );

  final DateTime date;
  final String? lessonType;
  final String? topic;

  /// `null` — відмітки ще немає.
  final AttendanceStatus? status;
  final int? grade;
  final bool madeUp;
}

/// Результат у закритій відомості (`MyJournalSheetDto`).
class JournalSheet {
  const JournalSheet({
    required this.kind,
    required this.admitted,
    this.finalGrade,
    this.nationalGrade,
    this.controlDate,
  });

  factory JournalSheet.fromJson(Map<String, dynamic> json) => JournalSheet(
    kind: json['kind'] as String? ?? 'REGULAR',
    admitted: json['admitted'] == true,
    finalGrade: (json['finalGrade'] as num?)?.toInt(),
    nationalGrade: NationalGrade.fromApi(json['nationalGrade']),
    controlDate: json['controlDate'] is String
        ? DateTime.tryParse(json['controlDate'] as String)
        : null,
  );

  /// `REGULAR` / `RETAKE` / `COMMISSION`.
  final String kind;
  final bool admitted;
  final int? finalGrade;
  final NationalGrade? nationalGrade;
  final DateTime? controlDate;
}

class JournalStats {
  const JournalStats({
    this.lessons = 0,
    this.present = 0,
    this.late = 0,
    this.absent = 0,
    this.excused = 0,
    this.madeUp = 0,
    this.averageGrade,
  });

  factory JournalStats.fromJson(Map<String, dynamic> json) {
    int n(String k) => (json[k] as num?)?.toInt() ?? 0;
    return JournalStats(
      lessons: n('lessons'),
      present: n('present'),
      late: n('late'),
      absent: n('absent'),
      excused: n('excused'),
      madeUp: n('madeUp'),
      averageGrade: (json['averageGrade'] as num?)?.toDouble(),
    );
  }

  final int lessons;
  final int present;
  final int late;
  final int absent;
  final int excused;
  final int madeUp;
  final double? averageGrade;

  /// Занять із відміткою.
  int get marked => present + late + absent + excused;

  /// Пропуски (з поважною причиною теж).
  int get missed => absent + excused;
}

/// Чинна семестрова оцінка (`result`).
class JournalResult {
  const JournalResult({
    this.finalGrade,
    this.nationalGrade,
    this.attempt = 1,
    this.isAdjusted = false,
  });

  factory JournalResult.fromJson(Map<String, dynamic> json) => JournalResult(
    finalGrade: (json['finalGrade'] as num?)?.toInt(),
    nationalGrade: NationalGrade.fromApi(json['nationalGrade']),
    attempt: (json['attempt'] as num?)?.toInt() ?? 1,
    isAdjusted: json['isAdjusted'] == true,
  );

  final int? finalGrade;
  final NationalGrade? nationalGrade;
  final int attempt;
  final bool isAdjusted;
}

/// Дисципліна семестру (`MyJournalDisciplineDto`).
class JournalDiscipline {
  const JournalDiscipline({
    required this.componentTermId,
    required this.subjectName,
    required this.semesterNumber,
    required this.gradeScale,
    this.componentCode,
    this.controlForm,
    this.lessons = const [],
    this.stats = const JournalStats(),
    this.currentGrade,
    this.sheets = const [],
    this.result,
  });

  factory JournalDiscipline.fromJson(Map<String, dynamic> json) =>
      JournalDiscipline(
        componentTermId: json['componentTermId'] as String,
        subjectName: json['subjectName'] as String,
        componentCode: json['componentCode'] as String?,
        semesterNumber: (json['semesterNumber'] as num).toInt(),
        gradeScale: GradeScale.fromApi(json['gradeScale']),
        controlForm: ControlForm.fromApi(json['controlForm']),
        lessons: [
          for (final l in (json['lessons'] as List? ?? const []))
            JournalLesson.fromJson(Map<String, dynamic>.from(l as Map)),
        ],
        stats: json['stats'] is Map
            ? JournalStats.fromJson(Map<String, dynamic>.from(json['stats']))
            : const JournalStats(),
        currentGrade: (json['currentGrade'] as num?)?.toInt(),
        sheets: [
          for (final s in (json['sheets'] as List? ?? const []))
            JournalSheet.fromJson(Map<String, dynamic>.from(s as Map)),
        ],
        result: json['result'] is Map
            ? JournalResult.fromJson(Map<String, dynamic>.from(json['result']))
            : null,
      );

  final String componentTermId;
  final String subjectName;
  final String? componentCode;

  /// Наскрізний семестр групи (1…8).
  final int semesterNumber;
  final GradeScale gradeScale;
  final ControlForm? controlForm;
  final List<JournalLesson> lessons;
  final JournalStats stats;

  /// Семестрова за атестаціями — після закриття основної відомості.
  final int? currentGrade;
  final List<JournalSheet> sheets;
  final JournalResult? result;

  /// Семестр навчального року (1 — осінь, 2 — весна), як у макетах.
  int get term => AcademicCalendar.termOfSemester(semesterNumber);

  /// Підсумкова числова оцінка: семестрова, інакше за атестаціями.
  int? get finalNumeric => result?.finalGrade ?? currentGrade;

  /// Чи є підсумок (числовий або «зараховано»).
  bool get hasFinal => finalNumeric != null || result?.nationalGrade != null;

  /// Значення для `ListItem/Grade`: підсумок, інакше поточний середній бал
  /// (з однією цифрою після коми), інакше `—`.
  String get displayValue {
    final n = finalNumeric;
    if (n != null) return '$n';
    final national = result?.nationalGrade;
    if (national != null) return national.short;
    final avg = stats.averageGrade;
    if (avg != null) return formatAverage(avg);
    return '—';
  }

  /// Дата останнього підсумку (для «Останні оцінки»).
  DateTime? get lastResultDate {
    DateTime? latest;
    for (final s in sheets) {
      final d = s.controlDate;
      if (d != null && (latest == null || d.isAfter(latest))) latest = d;
    }
    return latest;
  }

  /// Відвідуваність, %; `null` — відміток ще немає.
  int? get attendancePercent {
    final marked = stats.marked;
    if (marked == 0) return null;
    return ((stats.present + stats.late) * 100 / marked).round();
  }
}

/// `MyJournalDto`.
class MyJournal {
  const MyJournal({
    required this.academicYear,
    this.groupName,
    this.semesters = const [],
    this.disciplines = const [],
  });

  factory MyJournal.fromJson(Map<String, dynamic> json) => MyJournal(
    academicYear: json['academicYear'] as String,
    groupName: json['groupName'] as String?,
    semesters: [
      for (final s in (json['semesters'] as List? ?? const []))
        (s as num).toInt(),
    ],
    disciplines: [
      for (final d in (json['disciplines'] as List? ?? const []))
        JournalDiscipline.fromJson(Map<String, dynamic>.from(d as Map)),
    ],
  );

  final String academicYear;
  final String? groupName;
  final List<int> semesters;
  final List<JournalDiscipline> disciplines;

  /// Дисципліни семестру навчального року (`term` 1/2) або всі (`null`).
  List<JournalDiscipline> forTerm(int? term) => term == null
      ? disciplines
      : disciplines.where((d) => d.term == term).toList();
}

/// Середній бал: `10.4` (як у макетах — з крапкою, одна цифра).
String formatAverage(double v) => v.toStringAsFixed(1);

/// Середній бал за підсумками. Шкали не змішуються: рахуємо за
/// 12-бальною, а якщо таких дисциплін немає — за 5-бальною.
class GradeAverage {
  const GradeAverage({
    required this.value,
    required this.count,
    required this.scale,
  });

  final double value;
  final int count;
  final GradeScale scale;

  static GradeAverage? of(Iterable<JournalDiscipline> disciplines) {
    for (final scale in GradeScale.values) {
      final grades = [
        for (final d in disciplines)
          if (d.gradeScale == scale && d.finalNumeric != null) d.finalNumeric!,
      ];
      if (grades.isNotEmpty) {
        final sum = grades.fold<int>(0, (a, b) => a + b);
        return GradeAverage(
          value: sum / grades.length,
          count: grades.length,
          scale: scale,
        );
      }
    }
    return null;
  }
}
