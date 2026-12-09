/// Педагогічне навантаження викладача — `GET /teacher-load/my?academicYear`
/// (`MyTeacherLoadDto` у `src/curriculum/teacher-load/dto/teacher-load.dto.ts`).
library;

double _d(Object? v) => (v as num?)?.toDouble() ?? 0;

/// Дисципліна (компонент) у навантаженні.
class LoadComponent {
  const LoadComponent({
    required this.name,
    required this.semesterNumber,
    this.code,
    this.groupCount = 0,
    this.studentCount = 0,
    this.lecture = 0,
    this.practicalLab = 0,
    this.seminar = 0,
    this.independent = 0,
    this.examPrep = 0,
    this.other = 0,
    this.subtotal = 0,
  });

  factory LoadComponent.fromJson(Map<String, dynamic> json) {
    final t = json['totalHours'] is Map
        ? Map<String, dynamic>.from(json['totalHours'] as Map)
        : const <String, dynamic>{};
    final main =
        _d(t['lecture']) +
        _d(t['practicalLab']) +
        _d(t['seminar']) +
        _d(t['independent']) +
        _d(t['examPrep']);
    final subtotal = _d(t['subtotal']);
    return LoadComponent(
      name: json['componentName'] as String? ?? 'Дисципліна',
      code: json['componentCode'] as String?,
      semesterNumber: (json['semesterNumber'] as num?)?.toInt() ?? 0,
      groupCount: (json['groupCount'] as num?)?.toInt() ?? 0,
      studentCount: (json['studentCount'] as num?)?.toInt() ?? 0,
      lecture: _d(t['lecture']),
      practicalLab: _d(t['practicalLab']),
      seminar: _d(t['seminar']),
      independent: _d(t['independent']),
      examPrep: _d(t['examPrep']),
      other: subtotal - main > 0.005 ? subtotal - main : 0,
      subtotal: subtotal,
    );
  }

  final String name;
  final String? code;
  final int semesterNumber;
  final int groupCount;
  final int studentCount;
  final double lecture;
  final double practicalLab;
  final double seminar;
  final double independent;
  final double examPrep;

  /// Контроль, практика, курсові, атестація тощо (решта `subtotal`).
  final double other;
  final double subtotal;
}

/// Робочий план, у якому задіяний викладач.
class LoadPlan {
  const LoadPlan({
    required this.label,
    required this.totalTeachingHours,
    this.components = const [],
  });

  factory LoadPlan.fromJson(Map<String, dynamic> json) => LoadPlan(
    label: json['label'] as String? ?? 'Робочий план',
    totalTeachingHours: _d(json['totalTeachingHours']),
    components: [
      for (final c in (json['components'] as List? ?? const []))
        LoadComponent.fromJson(Map<String, dynamic>.from(c as Map)),
    ],
  );

  final String label;
  final double totalTeachingHours;
  final List<LoadComponent> components;
}

class TeacherLoad {
  const TeacherLoad({
    required this.hasTeacher,
    this.academicYear,
    this.totalTeachingHours = 0,
    this.teachingHoursLimit = 0,
    this.exceeded = false,
    this.disciplineCount = 0,
    this.diplomaQuota,
    this.diplomaHoursPlanned = 0,
    this.diplomaHoursActual = 0,
    this.diplomaReviewHours = 0,
    this.plans = const [],
  });

  factory TeacherLoad.fromJson(Map<String, dynamic> json) => TeacherLoad(
    hasTeacher: json['teacher'] is Map,
    academicYear: json['academicYear'] as String?,
    totalTeachingHours: _d(json['totalTeachingHours']),
    teachingHoursLimit: _d(json['teachingHoursLimit']),
    exceeded: json['teachingHoursExceeded'] == true,
    disciplineCount: (json['disciplineCount'] as num?)?.toInt() ?? 0,
    diplomaQuota: (json['diplomaQuota'] as num?)?.toInt(),
    diplomaHoursPlanned: _d(json['diplomaHoursPlanned']),
    diplomaHoursActual: _d(json['diplomaHoursActual']),
    diplomaReviewHours: _d(json['diplomaReviewHours']),
    plans: [
      for (final p in (json['plans'] as List? ?? const []))
        LoadPlan.fromJson(Map<String, dynamic>.from(p as Map)),
    ],
  );

  /// `false` — у користувача немає профілю викладача.
  final bool hasTeacher;
  final String? academicYear;
  final double totalTeachingHours;

  /// 720 × ставка, год/рік.
  final double teachingHoursLimit;
  final bool exceeded;
  final int disciplineCount;
  final int? diplomaQuota;
  final double diplomaHoursPlanned;
  final double diplomaHoursActual;
  final double diplomaReviewHours;
  final List<LoadPlan> plans;

  /// Заповненість ліміту, 0…100 (може перевищувати 100).
  int get percentOfLimit => teachingHoursLimit <= 0
      ? 0
      : (totalTeachingHours / teachingHoursLimit * 100).round();

  bool get hasDiploma =>
      diplomaQuota != null ||
      diplomaHoursPlanned > 0 ||
      diplomaHoursActual > 0 ||
      diplomaReviewHours > 0;
}

/// `1234.5` → `1234,5`; цілі — без дробової частини.
String formatHours(double h) {
  final rounded = (h * 10).round() / 10;
  return rounded == rounded.roundToDouble()
      ? rounded.toInt().toString()
      : rounded.toString().replaceAll('.', ',');
}
