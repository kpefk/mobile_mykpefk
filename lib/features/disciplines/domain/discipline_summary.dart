/// Дисципліни груп із заняттями в журналі (`GET /attendance/grid/options`,
/// `JournalGridOptionDto`) і зведена відвідуваність та середній бал
/// дисципліни групи (`GET /attendance/summary`, `AttendanceSummaryDto`).
library;

class JournalOption {
  const JournalOption({
    required this.groupId,
    required this.groupName,
    required this.componentTermId,
    required this.subjectName,
    required this.academicYear,
    required this.semesterNumber,
    this.componentCode,
    this.sessionCount = 0,
    this.isOwn = false,
  });

  factory JournalOption.fromJson(Map<String, dynamic> json) => JournalOption(
    groupId: json['groupId'] as String,
    groupName: json['groupName'] as String? ?? '',
    componentTermId: json['componentTermId'] as String,
    subjectName: (json['subjectName'] as String?)?.isNotEmpty == true
        ? json['subjectName'] as String
        : 'Дисципліна',
    componentCode: json['componentCode'] as String?,
    academicYear: json['academicYear'] as String,
    semesterNumber: (json['semesterNumber'] as num).toInt(),
    sessionCount: (json['sessionCount'] as num?)?.toInt() ?? 0,
    isOwn: json['isOwn'] == true,
  );

  final String groupId;
  final String groupName;
  final String componentTermId;
  final String subjectName;
  final String? componentCode;
  final String academicYear;

  /// Наскрізний семестр групи.
  final int semesterNumber;

  /// Проведених занять (сторінок журналу).
  final int sessionCount;

  /// Користувач сам веде заняття з цієї дисципліни в групі.
  final bool isOwn;
}

class StudentSummary {
  const StudentSummary({
    required this.studentId,
    required this.fullName,
    this.totalLessons = 0,
    this.attended = 0,
    this.late = 0,
    this.absent = 0,
    this.excused = 0,
    this.percent = 0,
    this.averageGrade,
  });

  factory StudentSummary.fromJson(Map<String, dynamic> json) => StudentSummary(
    studentId: json['studentId'] as String,
    fullName: (json['fullName'] as String?)?.trim().isNotEmpty == true
        ? (json['fullName'] as String).trim()
        : 'Без імені',
    totalLessons: (json['totalLessons'] as num?)?.toInt() ?? 0,
    attended: (json['attended'] as num?)?.toInt() ?? 0,
    late: (json['late'] as num?)?.toInt() ?? 0,
    absent: (json['absent'] as num?)?.toInt() ?? 0,
    excused: (json['excused'] as num?)?.toInt() ?? 0,
    percent: (json['attendancePercent'] as num?)?.round() ?? 0,
    averageGrade: (json['averageGrade'] as num?)?.toDouble(),
  );

  final String studentId;
  final String fullName;
  final int totalLessons;
  final int attended;
  final int late;
  final int absent;

  /// Пропуски з поважної причини (н/п).
  final int excused;

  /// 0…100, ціле (присутній + запізнився).
  final int percent;
  final double? averageGrade;

  /// Нижче 75 % — ризик (як у сповіщеннях бекенду).
  bool get atRisk => totalLessons > 0 && percent < 75;
}

class DisciplineSummary {
  const DisciplineSummary({
    required this.subjectName,
    this.students = const [],
  });

  factory DisciplineSummary.fromJson(Map<String, dynamic> json) =>
      DisciplineSummary(
        subjectName: json['subjectName'] as String? ?? 'Дисципліна',
        students: [
          for (final s in (json['students'] as List? ?? const []))
            StudentSummary.fromJson(Map<String, dynamic>.from(s as Map)),
        ],
      );

  final String subjectName;
  final List<StudentSummary> students;

  int get totalLessons => students.isEmpty
      ? 0
      : students.map((s) => s.totalLessons).reduce((a, b) => a > b ? a : b);

  /// Середня відвідуваність студентів (або `null`, якщо занять не було).
  int? get averagePercent {
    final withLessons = [for (final s in students) if (s.totalLessons > 0) s];
    if (withLessons.isEmpty) return null;
    return (withLessons.fold(0, (n, s) => n + s.percent) / withLessons.length)
        .round();
  }

  /// Середнє серед середніх балів студентів з оцінками.
  double? get averageGrade {
    final graded = [
      for (final s in students)
        if (s.averageGrade != null) s.averageGrade!,
    ];
    if (graded.isEmpty) return null;
    return graded.reduce((a, b) => a + b) / graded.length;
  }
}
