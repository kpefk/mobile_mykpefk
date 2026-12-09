/// Академічні групи — `GET /groups`, `GET /groups/:id`
/// (`src/groups/groups.service.ts`: група + куратор + метадані першого
/// студента групи з ЄДЕБО).
library;

/// Куратор (`CURATOR_SELECT`).
class GroupCurator {
  const GroupCurator({
    required this.id,
    required this.lastName,
    required this.firstName,
    this.middleName,
    this.position,
  });

  factory GroupCurator.fromJson(Map<String, dynamic> json) => GroupCurator(
    id: json['id'] as String,
    lastName: json['lastName'] as String? ?? '',
    firstName: json['firstName'] as String? ?? '',
    middleName: json['middleName'] as String?,
    position: json['positionName'] as String?,
  );

  final String id;
  final String lastName;
  final String firstName;
  final String? middleName;
  final String? position;

  String get fullName =>
      [lastName, firstName, ?middleName].where((p) => p.isNotEmpty).join(' ');
}

/// Студент у складі групи (`GET /groups/:id` → `students`).
class GroupMember {
  const GroupMember({
    required this.id,
    required this.fullName,
    this.hasAccount = false,
  });

  factory GroupMember.fromJson(Map<String, dynamic> json) => GroupMember(
    id: json['id'] as String,
    fullName: (json['personFIO'] as String?)?.trim().isNotEmpty == true
        ? (json['personFIO'] as String).trim()
        : 'Без імені',
    hasAccount: json['userId'] != null,
  );

  final String id;
  final String fullName;

  /// Чи має студент акаунт у системі.
  final bool hasAccount;
}

class CollegeGroup {
  const CollegeGroup({
    required this.id,
    required this.name,
    this.curator,
    this.archived = false,
    this.shift = 1,
    this.course,
    this.speciality,
    this.studyProgram,
    this.educationForm,
    this.studentsCount = 0,
    this.students = const [],
  });

  factory CollegeGroup.fromJson(Map<String, dynamic> json) {
    final curator = json['curator'];
    return CollegeGroup(
      id: json['id'] as String,
      name: json['name'] as String,
      curator: curator is Map
          ? GroupCurator.fromJson(Map<String, dynamic>.from(curator))
          : null,
      archived: json['archivedAt'] != null,
      shift: (json['shift'] as num?)?.toInt() ?? 1,
      course: (json['course'] as num?)?.toInt(),
      speciality: json['fullSpecialityName'] as String?,
      studyProgram: json['studyProgramName'] as String?,
      educationForm: json['educationFormName'] as String?,
      studentsCount: (json['studentsCount'] as num?)?.toInt() ?? 0,
      students: [
        for (final s in (json['students'] as List? ?? const []))
          GroupMember.fromJson(Map<String, dynamic>.from(s as Map)),
      ],
    );
  }

  final String id;
  final String name;
  final GroupCurator? curator;
  final bool archived;

  /// Зміна навчання (1 — ранкова, 2 — післяобідня).
  final int shift;
  final int? course;
  final String? speciality;
  final String? studyProgram;
  final String? educationForm;
  final int studentsCount;

  /// Лише у `GET /groups/:id`.
  final List<GroupMember> students;

  /// `2 курс · Денна · 25 студентів` — без порожніх частин.
  String metaLine(String studentsLabel) => [
    if (course != null) '$course курс',
    ?educationForm,
    studentsLabel,
  ].join(' · ');
}

/// Фільтр списку груп.
enum GroupsFilter {
  active('Активні'),
  noCurator('Без куратора'),
  archived('Архів');

  const GroupsFilter(this.label);

  final String label;

  static GroupsFilter fromName(String? v) =>
      values.where((f) => f.name == v).firstOrNull ?? active;

  /// Як «Групи без куратора» на головній адміністратора
  /// (`curatorId: null, archivedAt: null`).
  bool matches(CollegeGroup g) => switch (this) {
    active => !g.archived,
    noCurator => !g.archived && g.curator == null,
    archived => g.archived,
  };
}
