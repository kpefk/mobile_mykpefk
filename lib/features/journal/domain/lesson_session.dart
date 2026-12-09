/// Журнал заняття викладача — `src/attendance/dto/attendance.dto.ts`
/// бекенду (`LessonSlotDto`, `LessonSessionDto`, `AttendanceRowDto`).
library;

import '../../grades/domain/my_journal.dart' show AttendanceStatus;

export '../../grades/domain/my_journal.dart' show AttendanceStatus;

extension AttendanceStatusApi on AttendanceStatus {
  String get apiValue => switch (this) {
    AttendanceStatus.present => 'PRESENT',
    AttendanceStatus.late => 'LATE',
    AttendanceStatus.absent => 'ABSENT',
    AttendanceStatus.excused => 'EXCUSED',
  };

  /// Пропуск (без оцінки за заняття).
  bool get isAbsence =>
      this == AttendanceStatus.absent || this == AttendanceStatus.excused;
}

/// Заняття викладача на дату — `GET /attendance/lessons?date=` (`LessonSlotDto`).
class LessonSlot {
  const LessonSlot({
    required this.scheduleEntryId,
    required this.groupId,
    required this.groupName,
    required this.subjectName,
    required this.slotNumber,
    required this.startTime,
    required this.endTime,
    this.subgroupNumber,
    this.classroomNumber,
    this.isSubstituteTeacher = false,
    this.hasSession = false,
    this.sessionId,
    this.topic,
  });

  factory LessonSlot.fromJson(Map<String, dynamic> json) => LessonSlot(
    scheduleEntryId: json['scheduleEntryId'] as String,
    groupId: json['groupId'] as String,
    groupName: json['groupName'] as String,
    subjectName: json['subjectName'] as String,
    slotNumber: (json['slotNumber'] as num).toInt(),
    startTime: json['startTime'] as String? ?? '',
    endTime: json['endTime'] as String? ?? '',
    subgroupNumber: (json['subgroupNumber'] as num?)?.toInt(),
    classroomNumber: json['classroomNumber'] as String?,
    isSubstituteTeacher: json['isSubstituteTeacher'] == true,
    hasSession: json['hasSession'] == true,
    sessionId: json['sessionId'] as String?,
    topic: json['topic'] as String?,
  );

  final String scheduleEntryId;
  final String groupId;
  final String groupName;
  final String subjectName;
  final int slotNumber;
  final String startTime;
  final String endTime;
  final int? subgroupNumber;
  final String? classroomNumber;
  final bool isSubstituteTeacher;

  /// Сторінка журналу на цю дату вже існує.
  final bool hasSession;
  final String? sessionId;
  final String? topic;
}

/// Рядок студента (`AttendanceRowDto`). Без запису бекенд повертає `ABSENT`.
class JournalRow {
  const JournalRow({
    required this.studentId,
    required this.fullName,
    required this.status,
    this.userId,
    this.grade,
    this.comment,
    this.madeUp = false,
  });

  factory JournalRow.fromJson(Map<String, dynamic> json) => JournalRow(
    studentId: json['studentId'] as String,
    fullName: json['fullName'] as String,
    userId: json['userId'] as String?,
    status: AttendanceStatus.fromApi(json['status']) ?? AttendanceStatus.absent,
    grade: (json['grade'] as num?)?.toInt(),
    comment: json['comment'] as String?,
    madeUp: json['madeUp'] == true,
  );

  final String studentId;
  final String fullName;
  final String? userId;
  final AttendanceStatus status;
  final int? grade;
  final String? comment;
  final bool madeUp;

  JournalRow copyWith({AttendanceStatus? status, int? Function()? grade}) =>
      JournalRow(
        studentId: studentId,
        fullName: fullName,
        userId: userId,
        status: status ?? this.status,
        grade: grade == null ? this.grade : grade(),
        comment: comment,
        madeUp: madeUp,
      );

  /// Елемент `SaveRecordsDto.records`. `comment` передаємо наявний — інакше
  /// бекенд його зітре; `madeUp` не передаємо (значення не змінюється).
  Map<String, dynamic> toRecordJson() => {
    'studentId': studentId,
    'status': status.apiValue,
    'grade': grade,
    'comment': comment,
  };
}

/// Сторінка журналу заняття (`LessonSessionDto`).
class LessonSession {
  const LessonSession({
    required this.id,
    required this.date,
    required this.groupId,
    required this.groupName,
    required this.subjectName,
    required this.slotNumber,
    required this.startTime,
    required this.endTime,
    required this.lessonType,
    required this.rows,
    this.subgroupNumber = 0,
    this.topic,
    this.canEdit = false,
    this.canCarryOver = false,
    this.gradeMax = 12,
  });

  factory LessonSession.fromJson(Map<String, dynamic> json) => LessonSession(
    id: json['id'] as String,
    date: DateTime.parse(json['date'] as String),
    groupId: json['groupId'] as String,
    groupName: json['groupName'] as String,
    subjectName: json['subjectName'] as String,
    slotNumber: (json['slotNumber'] as num).toInt(),
    startTime: json['startTime'] as String? ?? '',
    endTime: json['endTime'] as String? ?? '',
    subgroupNumber: (json['subgroupNumber'] as num?)?.toInt() ?? 0,
    lessonType: json['lessonType'] as String? ?? '',
    topic: json['topic'] as String?,
    canEdit: json['canEdit'] == true,
    canCarryOver: json['canCarryOver'] == true,
    gradeMax: (json['gradeMax'] as num?)?.toInt() ?? 12,
    rows: [
      for (final r in (json['rows'] as List? ?? const []))
        JournalRow.fromJson(Map<String, dynamic>.from(r as Map)),
    ],
  );

  final String id;
  final DateTime date;
  final String groupId;
  final String groupName;
  final String subjectName;
  final int slotNumber;
  final String startTime;
  final String endTime;

  /// 0 — уся група.
  final int subgroupNumber;

  /// `LessonType` бекенду (`LAB`, `LECTURE`…).
  final String lessonType;
  final String? topic;

  /// Викладач заняття й дата в межах 30 днів поточного семестру.
  final bool canEdit;

  /// Є попереднє заняття групи сьогодні з відмітками.
  final bool canCarryOver;

  /// Максимальна поточна оцінка за шкалою дисципліни (5 або 12).
  final int gradeMax;
  final List<JournalRow> rows;
}

/// Мінімальна поточна оцінка (`GRADE_MIN` бекенду).
const gradeMin = 1;
