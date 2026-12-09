/// Тижневий розклад групи чи викладача на семестр — маршрути перегляду
/// `GET /schedule`, `GET /schedule/by-teacher/:teacherId`,
/// `GET /schedule/eligible-groups` (`src/schedule/dto/schedule.dto.ts`).
/// На відміну від `/schedule/me` це шаблон тижня, а не заняття на дати.
library;

import '../../schedule/domain/schedule.dart' show LessonKind;

/// `WeekParity`: щотижня або лише непарні / парні тижні.
enum WeekParity {
  every(null),
  odd('Непарні тижні'),
  even('Парні тижні');

  const WeekParity(this.label);

  final String? label;

  static WeekParity fromApi(Object? v) => switch (v) {
    'ODD' => odd,
    'EVEN' => even,
    _ => every,
  };
}

/// Розклад дзвінків (`BELL_TIMES` / `BELL_TIMES_SHIFT_2` у
/// `src/schedule/schedule.constants.ts`). Окремого маршруту бекенд не має.
abstract final class BellTimes {
  static const _shift1 = {
    1: ('08:30', '09:50'),
    2: ('10:00', '11:20'),
    3: ('11:50', '13:10'),
    4: ('13:20', '14:40'),
  };
  static const _shift2 = {
    1: ('14:50', '16:10'),
    2: ('16:20', '17:40'),
    3: ('18:10', '19:30'),
    4: ('19:40', '21:00'),
  };

  /// Час пари для зміни групи (1 — ранкова, 2 — післяобідня).
  static (String, String)? of(int slot, {int shift = 1}) =>
      (shift == 2 ? _shift2 : _shift1)[slot];
}

/// Заняття тижневого розкладу (`ScheduleEntryDto`; для розкладу викладача —
/// `CrossScheduleEntryDto` з `groupName`).
class TimetableEntry {
  const TimetableEntry({
    required this.id,
    required this.dayOfWeek,
    required this.slotNumber,
    required this.subjectName,
    required this.kind,
    this.parity = WeekParity.every,
    this.subgroupNumber,
    this.teacherName,
    this.classroomNumber,
    this.groupName,
    this.online = false,
    this.dateFrom,
    this.dateTo,
  });

  factory TimetableEntry.fromJson(Map<String, dynamic> json) {
    final teacher = json['teacher'];
    final room = json['classroom'];
    return TimetableEntry(
      id: json['id'] as String,
      dayOfWeek: (json['dayOfWeek'] as num).toInt(),
      slotNumber: (json['slotNumber'] as num).toInt(),
      subjectName: json['subjectName'] as String? ?? 'Дисципліна',
      kind: LessonKind.fromApi(json['lessonType']),
      parity: WeekParity.fromApi(json['weekParity']),
      subgroupNumber: (json['subgroupNumber'] as num?)?.toInt(),
      teacherName: teacher is Map ? teacher['shortName'] as String? : null,
      classroomNumber: room is Map ? room['number']?.toString() : null,
      groupName: json['groupName'] as String?,
      online: (json['onlineUrl'] as String?)?.isNotEmpty == true,
      dateFrom: json['dateFrom'] as String?,
      dateTo: json['dateTo'] as String?,
    );
  }

  final String id;

  /// 1 = Пн … 5 = Пт, 6 = Сб.
  final int dayOfWeek;
  final int slotNumber;
  final String subjectName;
  final LessonKind kind;
  final WeekParity parity;
  final int? subgroupNumber;
  final String? teacherName;
  final String? classroomNumber;

  /// Лише в розкладі викладача.
  final String? groupName;
  final bool online;

  /// Лише субота: межі дат `YYYY-MM-DD`.
  final String? dateFrom;
  final String? dateTo;

  /// Підпис періодичності: «Непарні тижні», «1 підгрупа» тощо.
  String? get periodLabel {
    final parts = [
      ?parity.label,
      if (subgroupNumber != null) '$subgroupNumber підгр.',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}

/// Тиждень занять: впорядковано за днем, парою й парністю.
class Timetable {
  Timetable(List<TimetableEntry> entries, {this.shift, this.isDraft = false})
    : entries = [...entries]
        ..sort((a, b) {
          final d = a.dayOfWeek.compareTo(b.dayOfWeek);
          if (d != 0) return d;
          final s = a.slotNumber.compareTo(b.slotNumber);
          if (s != 0) return s;
          return a.parity.index.compareTo(b.parity.index);
        });

  final List<TimetableEntry> entries;

  /// Зміна групи (для часу пар); `null` — розклад викладача (групи різних
  /// змін), час не показуємо.
  final int? shift;

  /// `ScheduleStatus.DRAFT` — розклад ще не опубліковано.
  final bool isDraft;

  List<TimetableEntry> on(int dayOfWeek) => [
    for (final e in entries)
      if (e.dayOfWeek == dayOfWeek) e,
  ];

  /// Чи є заняття в суботу (інакше показуємо Пн–Пт).
  bool get hasSaturday => entries.any((e) => e.dayOfWeek == 6);

  bool get isEmpty => entries.isEmpty;
}

/// Результат `GET /schedule?groupId&academicYear&semesterNumber`
/// (`ScheduleResponseDto`).
class GroupTimetableResult {
  const GroupTimetableResult({this.timetable, this.warnings = const []});

  factory GroupTimetableResult.fromJson(Map<String, dynamic> json) {
    final s = json['schedule'];
    return GroupTimetableResult(
      timetable: s is Map
          ? Timetable(
              [
                for (final e in (s['entries'] as List? ?? const []))
                  TimetableEntry.fromJson(Map<String, dynamic>.from(e as Map)),
              ],
              shift: (s['shift'] as num?)?.toInt() ?? 1,
              isDraft: s['status'] == 'DRAFT',
            )
          : null,
      warnings: [
        for (final w in (json['warnings'] as List? ?? const []))
          if (w is String) w,
      ],
    );
  }

  /// `null` — розклад ще не складено (або немає робочого плану).
  final Timetable? timetable;
  final List<String> warnings;
}

/// Група з селектора (`EligibleGroupDto`).
class TimetableGroup {
  const TimetableGroup({
    required this.id,
    required this.name,
    this.semesterNumbers = const [],
    this.course,
  });

  factory TimetableGroup.fromJson(Map<String, dynamic> json) => TimetableGroup(
    id: json['groupId'] as String,
    name: json['groupName'] as String,
    semesterNumbers: [
      for (final n in (json['semesterNumbers'] as List? ?? const []))
        (n as num).toInt(),
    ],
    course: (json['course'] as num?)?.toInt(),
  );

  final String id;
  final String name;

  /// Наскрізні семестри робочого плану цього навчального року.
  final List<int> semesterNumbers;
  final int? course;

  /// Наскрізний семестр для семестру навчального року ([term] 1 — осінній,
  /// непарні номери; 2 — весняний, парні). Як `resolveSemesterForTerm`.
  int? semesterFor(int term) => semesterNumbers
      .where((n) => n.isOdd == (term == 1))
      .fold<int?>(null, (a, n) => a == null || n < a ? n : a);

  // Ключ `FutureProvider.family`.
  @override
  bool operator ==(Object other) =>
      other is TimetableGroup &&
      other.id == id &&
      other.semesterNumbers.join(',') == semesterNumbers.join(',');

  @override
  int get hashCode => Object.hash(id, semesterNumbers.join(','));
}

/// Викладач зі списку `GET /staff` (лише потрібні поля).
class StaffMember {
  const StaffMember({
    required this.id,
    required this.lastName,
    required this.firstName,
    this.middleName,
    this.position,
    this.isActive = true,
  });

  factory StaffMember.fromJson(Map<String, dynamic> json) => StaffMember(
    id: json['id'] as String,
    lastName: json['lastName'] as String? ?? '',
    firstName: json['firstName'] as String? ?? '',
    middleName: json['middleName'] as String?,
    position: json['positionName'] as String?,
    isActive: json['isActive'] != false,
  );

  final String id;
  final String lastName;
  final String firstName;
  final String? middleName;
  final String? position;
  final bool isActive;

  String get fullName =>
      [lastName, firstName, ?middleName].where((p) => p.isNotEmpty).join(' ');

  /// `Мельник А. С.`
  String get shortName {
    final initials = [
      firstName,
      ?middleName,
    ].where((p) => p.isNotEmpty).map((p) => '${p[0]}.').join(' ');
    return initials.isEmpty ? lastName : '$lastName $initials';
  }
}
