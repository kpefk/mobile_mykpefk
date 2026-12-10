/// Довідник студентів — `GET /students?status=` (`STUDENT_LIST_SELECT` у
/// `src/student/student.constants.ts`: дані ЄДЕБО без РНОКПП, паспорта й
/// студквитка). Доступ: завідувач відділення, заступник, директор,
/// адміністратор.
library;

/// Стан навчання — як `buildStatusWhere` бекенду.
enum StudentStatus {
  studying('Навчається'),
  academicLeave('Академвідпустка'),
  expelled('Відраховано'),
  finished('Завершив навчання');

  const StudentStatus(this.label);

  final String label;
}

class StudentRecord {
  const StudentRecord({
    required this.id,
    required this.fullName,
    this.hasAccount = false,
    this.groupName,
    this.courseName,
    this.courseId,
    this.speciality,
    this.studyProgram,
    this.educationForm,
    this.educationLevel,
    this.faculty,
    this.educationBegin,
    this.educationEnd,
    this.expelReason,
    this.academicLeave,
    this.isDualForm = false,
    this.isShortTerm = false,
    this.budgetTransfer,
    this.fundingSource,
  });

  factory StudentRecord.fromJson(Map<String, dynamic> json) => StudentRecord(
    id: json['id'] as String,
    fullName: (json['personFIO'] as String?)?.trim().isNotEmpty == true
        ? (json['personFIO'] as String).trim()
        : 'Без імені',
    hasAccount: json['userId'] != null,
    groupName: json['groupName'] as String?,
    courseName: json['courseName'] as String?,
    courseId: (json['courseId'] as num?)?.toInt(),
    speciality: json['fullSpecialityName'] as String?,
    studyProgram: json['studyProgramName'] as String?,
    educationForm: json['educationFormName'] as String?,
    educationLevel: json['qualificationGroupName'] as String?,
    faculty: json['facultyName'] as String?,
    educationBegin: _date(json['educationDateBegin']),
    educationEnd: _date(json['educationDateEnd']),
    expelReason: json['expelEducationTypeName'] as String?,
    academicLeave: json['academicLeaveTypeName'] as String?,
    isDualForm: json['isDualForm'] == true,
    isShortTerm: json['isShortTerm'] == true,
    budgetTransfer: json['budgetTransferCategoryName'] as String?,
    fundingSource: _nonEmpty(json['personEducationPaymentTypeName']),
  );

  static String? _nonEmpty(Object? v) =>
      v is String && v.trim().isNotEmpty ? v.trim() : null;

  static DateTime? _date(Object? v) =>
      v is String ? DateTime.tryParse(v)?.toLocal() : null;

  final String id;
  final String fullName;
  final bool hasAccount;
  final String? groupName;
  final String? courseName;

  /// Ідентифікатор курсу ЄДЕБО (1…) — порядок курсів.
  final int? courseId;
  final String? speciality;
  final String? studyProgram;
  final String? educationForm;

  /// Освітній рівень (`qualificationGroupName`).
  final String? educationLevel;
  final String? faculty;
  final DateTime? educationBegin;
  final DateTime? educationEnd;
  final String? expelReason;
  final String? academicLeave;
  final bool isDualForm;
  final bool isShortTerm;

  /// Категорія переведення на бюджет (`budgetTransferCategoryName`).
  final String? budgetTransfer;

  /// Джерело фінансування з ЄДЕБО (`personEducationPaymentTypeName`, бекенд
  /// `f9d75fd`): напр. «Кошти державного бюджету», «Кошти фізичних, юридичних
  /// осіб». `null`, якщо в ЄДЕБО не вказано.
  final String? fundingSource;

  StudentStatus statusAt(DateTime now) {
    if (expelReason != null) return StudentStatus.expelled;
    if (academicLeave != null) return StudentStatus.academicLeave;
    final end = educationEnd;
    if (end != null && end.isBefore(now)) return StudentStatus.finished;
    return StudentStatus.studying;
  }

  /// `КН-21 · 2 курс`.
  String get groupLine =>
      [if (groupName != null) 'Група $groupName', ?courseName].join(' · ');
}

/// Фільтр довідника (клієнтський — бекенд віддає всіх одним списком).
enum StudentsFilter {
  studying('Навчаються'),
  noAccount('Без акаунта'),
  inactive('Не навчаються'),
  all('Усі');

  const StudentsFilter(this.label);

  final String label;

  bool matches(StudentRecord s, DateTime now) {
    final studying = s.statusAt(now) == StudentStatus.studying;
    return switch (this) {
      StudentsFilter.studying => studying,
      StudentsFilter.noAccount => studying && !s.hasAccount,
      StudentsFilter.inactive => !studying,
      StudentsFilter.all => true,
    };
  }
}
