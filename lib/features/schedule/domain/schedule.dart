/// «Мій розклад» — відповідь `GET /schedule/me?from&to` (гілка бекенду
/// `feat/mobile-api`, `src/schedule/dto/schedule-me.dto.ts`).
library;

/// Стан заняття (`MyLessonStatus`).
enum LessonStatus {
  /// Відбудеться (можливо зі зміною — див. [ScheduleLesson.change]).
  scheduled,
  cancelled,

  /// Перенесено з цієї дати/пари (нове місце — `change.after`).
  moved;

  static LessonStatus fromApi(Object? v) => switch (v) {
    'CANCELLED' => cancelled,
    'MOVED' => moved,
    _ => scheduled,
  };
}

/// `SubstitutionType`.
enum ChangeType {
  cancelled,
  teacherChange,
  roomChange,
  moved,
  unknown;

  static ChangeType fromApi(Object? v) => switch (v) {
    'CANCELLED' => cancelled,
    'TEACHER_CHANGE' => teacherChange,
    'ROOM_CHANGE' => roomChange,
    'MOVED' => moved,
    _ => unknown,
  };
}

/// `LessonType` у `schema.prisma`.
enum LessonKind {
  lecture('LECTURE', 'Лекція'),
  practice('PRACTICE', 'Практична'),
  lab('LAB', 'Лабораторна'),
  seminar('SEMINAR', 'Семінар'),
  consultation('CONSULTATION', 'Консультація'),
  sprs('SPRS', 'СПРС'),
  semesterControl('SEMESTER_CONTROL', 'Контроль'),
  controlWorksCheck('CONTROL_WORKS_CHECK', 'Контрольна робота'),
  practiceSupervision('PRACTICE_SUPERVISION', 'Практика'),
  courseWorkSupervision('COURSE_WORK_SUPERVISION', 'Курсова робота'),
  diplomaCommittee('DIPLOMA_COMMITTEE', 'Захист'),
  preControlConsultation('PRE_CONTROL_CONSULTATION', 'Консультація'),
  other('', 'Заняття');

  const LessonKind(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static LessonKind fromApi(Object? v) =>
      values.firstWhere((k) => k.apiValue == v, orElse: () => other);
}

class TeacherRef {
  const TeacherRef({required this.id, required this.shortName});

  factory TeacherRef.fromJson(Map<String, dynamic> json) => TeacherRef(
    id: json['id'] as String,
    shortName: json['shortName'] as String,
  );

  final String id;

  /// `Ткачук М. І.`
  final String shortName;
}

class ClassroomRef {
  const ClassroomRef({required this.id, required this.number, this.name});

  factory ClassroomRef.fromJson(Map<String, dynamic> json) => ClassroomRef(
    id: json['id'] as String,
    number: json['number'].toString(),
    name: json['name'] as String?,
  );

  final String id;
  final String number;
  final String? name;
}

/// Стан заняття «до» або «після» зміни (`MyLessonStateDto`).
class LessonState {
  const LessonState({
    required this.date,
    required this.slotNumber,
    this.teacher,
    this.classroom,
  });

  factory LessonState.fromJson(Map<String, dynamic> json) => LessonState(
    date: DateTime.parse(json['date'] as String),
    slotNumber: (json['slotNumber'] as num).toInt(),
    teacher: _map(json['teacher'], TeacherRef.fromJson),
    classroom: _map(json['classroom'], ClassroomRef.fromJson),
  );

  final DateTime date;
  final int slotNumber;
  final TeacherRef? teacher;
  final ClassroomRef? classroom;
}

/// `MyLessonChangeDto`.
class LessonChange {
  const LessonChange({
    required this.type,
    required this.before,
    this.after,
    this.reason,
  });

  factory LessonChange.fromJson(Map<String, dynamic> json) => LessonChange(
    type: ChangeType.fromApi(json['type']),
    before: LessonState.fromJson(Map<String, dynamic>.from(json['before'])),
    after: _map(json['after'], LessonState.fromJson),
    reason: json['reason'] as String?,
  );

  final ChangeType type;
  final LessonState before;

  /// `null` для скасування.
  final LessonState? after;
  final String? reason;
}

/// Заняття на дату (`MyLessonDto`).
class ScheduleLesson {
  const ScheduleLesson({
    required this.entryId,
    required this.date,
    required this.slotNumber,
    required this.subjectName,
    required this.kind,
    required this.groupName,
    required this.status,
    this.startsAt,
    this.endsAt,
    this.subgroupNumber,
    this.teacher,
    this.classroom,
    this.onlineUrl,
    this.change,
    this.isSubstitute = false,
  });

  factory ScheduleLesson.fromJson(Map<String, dynamic> json) => ScheduleLesson(
    entryId: json['entryId'] as String,
    date: DateTime.parse(json['date'] as String),
    slotNumber: (json['slotNumber'] as num).toInt(),
    startsAt: json['startsAt'] as String?,
    endsAt: json['endsAt'] as String?,
    subjectName: json['subjectName'] as String,
    kind: LessonKind.fromApi(json['lessonType']),
    groupName: json['groupName'] as String? ?? '',
    subgroupNumber: (json['subgroupNumber'] as num?)?.toInt(),
    teacher: _map(json['teacher'], TeacherRef.fromJson),
    classroom: _map(json['classroom'], ClassroomRef.fromJson),
    onlineUrl: json['onlineUrl'] as String?,
    status: LessonStatus.fromApi(json['status']),
    change: _map(json['change'], LessonChange.fromJson),
    isSubstitute: json['isSubstitute'] == true,
  );

  final String entryId;
  final DateTime date;
  final int slotNumber;

  /// `10:00` (дзвінки зміни групи); `null`, якщо пари немає в сітці.
  final String? startsAt;
  final String? endsAt;
  final String subjectName;
  final LessonKind kind;
  final String groupName;
  final int? subgroupNumber;
  final TeacherRef? teacher;
  final ClassroomRef? classroom;
  final String? onlineUrl;
  final LessonStatus status;
  final LessonChange? change;
  final bool isSubstitute;

  /// Заняття справді відбудеться в цей час (не скасоване й не перенесене звідси).
  bool get takesPlace => status == LessonStatus.scheduled;

  DateTime? get startTime => _at(startsAt);
  DateTime? get endTime => _at(endsAt);

  DateTime? _at(String? hhmm) {
    if (hhmm == null) return null;
    final parts = hhmm.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return DateTime(date.year, date.month, date.day, h, m);
  }
}

/// День розкладу (`MyScheduleDayDto`).
class ScheduleDay {
  const ScheduleDay({
    required this.date,
    required this.dayOfWeek,
    required this.lessons,
  });

  factory ScheduleDay.fromJson(Map<String, dynamic> json) => ScheduleDay(
    date: DateTime.parse(json['date'] as String),
    dayOfWeek: (json['dayOfWeek'] as num).toInt(),
    lessons: [
      for (final l in (json['lessons'] as List? ?? const []))
        ScheduleLesson.fromJson(Map<String, dynamic>.from(l as Map)),
    ],
  );

  final DateTime date;

  /// 1 = Пн … 7 = Нд.
  final int dayOfWeek;
  final List<ScheduleLesson> lessons;
}

/// Розклад за діапазон дат (`MyScheduleDto`).
class MySchedule {
  const MySchedule({required this.from, required this.to, required this.days});

  factory MySchedule.fromJson(Map<String, dynamic> json) => MySchedule(
    from: DateTime.parse(json['from'] as String),
    to: DateTime.parse(json['to'] as String),
    days: [
      for (final d in (json['days'] as List? ?? const []))
        ScheduleDay.fromJson(Map<String, dynamic>.from(d as Map)),
    ],
  );

  final DateTime from;
  final DateTime to;
  final List<ScheduleDay> days;

  List<ScheduleLesson> lessonsOn(DateTime date) {
    for (final d in days) {
      if (d.date.year == date.year &&
          d.date.month == date.month &&
          d.date.day == date.day) {
        return d.lessons;
      }
    }
    return const [];
  }

  /// Пара, що йде зараз, або найближча наступна (без скасованих і
  /// перенесених звідси). `null` — до кінця діапазону пар немає.
  ScheduleLesson? nextLesson(DateTime now) {
    for (final d in days) {
      for (final l in d.lessons) {
        if (!l.takesPlace) continue;
        final end = l.endTime;
        if (end != null && end.isAfter(now)) return l;
        final today = DateTime(now.year, now.month, now.day);
        if (end == null && !d.date.isBefore(today)) return l;
      }
    }
    return null;
  }
}

T? _map<T>(Object? v, T Function(Map<String, dynamic>) parse) =>
    v is Map ? parse(Map<String, dynamic>.from(v)) : null;
