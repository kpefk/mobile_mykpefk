/// «Моя група» — маршрути `/group-leader/*` бекенду
/// (`src/group-leader/group-leader.service.ts`, `group-attendance.service.ts`).
library;

/// Лічильники відвідуваності (`AttendanceCounts`). `absent` містить і
/// пропуски з поважної причини.
class AttendanceCounts {
  const AttendanceCounts({
    this.present = 0,
    this.late = 0,
    this.absent = 0,
    this.total = 0,
    this.rate,
  });

  factory AttendanceCounts.fromJson(Map<String, dynamic> json) =>
      AttendanceCounts(
        present: (json['present'] as num?)?.toInt() ?? 0,
        late: (json['late'] as num?)?.toInt() ?? 0,
        absent: (json['absent'] as num?)?.toInt() ?? 0,
        total: (json['total'] as num?)?.toInt() ?? 0,
        rate: (json['rate'] as num?)?.toDouble(),
      );

  final int present;
  final int late;
  final int absent;
  final int total;

  /// 0..1; `null` — відміток немає.
  final double? rate;

  /// Відсоток присутності або `null`.
  int? get percent => rate == null ? null : (rate! * 100).round();

  /// Нижче 75 % — ризик (як у сповіщеннях бекенду).
  bool get atRisk => percent != null && percent! < 75;
}

/// Звідки доступ до групи.
enum GroupAccess {
  curator('Куратор'),
  department('Відділення');

  const GroupAccess(this.label);

  final String label;

  static GroupAccess fromApi(Object? v) =>
      v == 'DEPARTMENT' ? department : curator;
}

/// Елемент `GET /group-leader/my-groups`.
class MyGroup {
  const MyGroup({
    required this.id,
    required this.name,
    required this.studentCount,
    required this.access,
    this.speciality,
    this.courseName,
    this.educationForm,
    this.attendance,
    this.sessions = 0,
  });

  factory MyGroup.fromJson(Map<String, dynamic> json) {
    final a = json['attendance'];
    return MyGroup(
      id: json['id'] as String,
      name: json['name'] as String,
      studentCount: (json['studentCount'] as num?)?.toInt() ?? 0,
      speciality: json['speciality'] as String?,
      courseName: json['courseName'] as String?,
      educationForm: json['educationForm'] as String?,
      access: GroupAccess.fromApi(json['access']),
      attendance: a is Map
          ? AttendanceCounts.fromJson(Map<String, dynamic>.from(a))
          : null,
      sessions: a is Map ? (a['sessions'] as num?)?.toInt() ?? 0 : 0,
    );
  }

  final String id;
  final String name;
  final int studentCount;
  final String? speciality;
  final String? courseName;
  final String? educationForm;
  final GroupAccess access;
  final AttendanceCounts? attendance;

  /// Проведених занять (сторінок журналу) з початку навчального року.
  final int sessions;
}

/// Студент групи (`GET /group-leader/:groupId/students`). Контакти батьків
/// у цій відповіді є, але застосунок їх не читає й не показує.
class GroupStudent {
  const GroupStudent({required this.id, required this.fullName, this.email});

  factory GroupStudent.fromJson(Map<String, dynamic> json) => GroupStudent(
    id: json['id'] as String,
    fullName: (json['fullName'] as String?)?.trim().isNotEmpty == true
        ? (json['fullName'] as String).trim()
        : 'Без імені',
    email: json['email'] as String?,
  );

  final String id;
  final String fullName;
  final String? email;
}

/// `GET /group-leader/:groupId/attendance` (`GroupAttendanceDto`).
class GroupAttendance {
  const GroupAttendance({
    required this.groupId,
    required this.academicYear,
    required this.sessions,
    required this.totals,
    this.month,
    this.students = const {},
    this.subjects = const [],
  });

  factory GroupAttendance.fromJson(Map<String, dynamic> json) =>
      GroupAttendance(
        groupId: json['groupId'] as String,
        academicYear: json['academicYear'] as String,
        month: json['month'] as String?,
        sessions: (json['sessions'] as num?)?.toInt() ?? 0,
        totals: json['totals'] is Map
            ? AttendanceCounts.fromJson(
                Map<String, dynamic>.from(json['totals']),
              )
            : const AttendanceCounts(),
        students: {
          for (final s in (json['students'] as List? ?? const []))
            (s as Map)['studentId'] as String: AttendanceCounts.fromJson(
              Map<String, dynamic>.from(s),
            ),
        },
        subjects: [
          for (final s in (json['subjects'] as List? ?? const []))
            SubjectAttendance.fromJson(Map<String, dynamic>.from(s as Map)),
        ],
      );

  final String groupId;
  final String academicYear;
  final String? month;
  final int sessions;
  final AttendanceCounts totals;

  /// studentId → лічильники.
  final Map<String, AttendanceCounts> students;
  final List<SubjectAttendance> subjects;
}

class SubjectAttendance {
  const SubjectAttendance({
    required this.subjectName,
    required this.sessions,
    required this.counts,
  });

  factory SubjectAttendance.fromJson(Map<String, dynamic> json) =>
      SubjectAttendance(
        subjectName: json['subjectName'] as String,
        sessions: (json['sessions'] as num?)?.toInt() ?? 0,
        counts: AttendanceCounts.fromJson(json),
      );

  final String subjectName;
  final int sessions;
  final AttendanceCounts counts;
}

/// Студент із його відвідуваністю — рядок списку «Моя група».
class GroupStudentRow {
  const GroupStudentRow(this.student, this.attendance);

  final GroupStudent student;
  final AttendanceCounts? attendance;

  /// Рядки за ПІБ із фільтром пошуку (без урахування регістру).
  static List<GroupStudentRow> build(
    List<GroupStudent> students,
    GroupAttendance? attendance, {
    String query = '',
  }) {
    final q = query.trim().toLowerCase();
    return [
      for (final s in students)
        if (q.isEmpty || s.fullName.toLowerCase().contains(q))
          GroupStudentRow(s, attendance?.students[s.id]),
    ];
  }
}
