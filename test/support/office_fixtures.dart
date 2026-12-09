// Відповіді бекенду для розділів адміністрації, керівництва й диспетчера
// (форми — з DTO і сервісів `src/schedule`, `src/groups`, `src/student`,
// `src/classroom`, `src/attendance`, `src/curriculum/teacher-load`).

/// `GET /schedule/eligible-groups?academicYear=2026-2027` (`EligibleGroupDto`).
const eligibleGroupsJson = [
  {
    'groupId': 'g-kn21',
    'groupName': 'КН-21',
    'hasWorkingCurriculum': true,
    'workingCurriculumId': 'wc-1',
    'semesterNumbers': [4, 3],
    'shift': 1,
    'course': 2,
  },
  {
    'groupId': 'g-ek31',
    'groupName': 'ЕК-31',
    'hasWorkingCurriculum': true,
    'workingCurriculumId': 'wc-2',
    'semesterNumbers': [5, 6],
    'shift': 2,
    'course': 3,
  },
];

Map<String, dynamic> _entry({
  required String id,
  required int day,
  required int slot,
  required String subject,
  String type = 'LECTURE',
  String parity = 'EVERY',
  int? subgroup,
  String? teacher = 'Мельник А. С.',
  String? room = '305',
  String? group,
}) => {
  'id': id,
  'dayOfWeek': day,
  'slotNumber': slot,
  'weekParity': parity,
  'dateFrom': null,
  'dateTo': null,
  'lessonType': type,
  'subgroupNumber': subgroup,
  'curriculumComponentTermId': 'ct-$id',
  'componentCode': 'ОК 1',
  'subjectName': subject,
  'teacher': teacher == null
      ? null
      : {
          'id': 't-melnyk',
          'lastName': 'Мельник',
          'firstName': 'Андрій',
          'middleName': 'Степанович',
          'shortName': teacher,
        },
  'classroom': room == null
      ? null
      : {'id': 'c-$room', 'number': room, 'name': 'Аудиторія $room'},
  'onlineUrl': null,
  'isLocked': false,
  'substitutions': <Object>[],
  'conflicts': <Object>[],
  'hasBlockingConflict': false,
  'createdAt': '2026-08-20T10:00:00.000Z',
  'updatedAt': '2026-08-20T10:00:00.000Z',
  'groupId': ?(group == null ? null : 'g-$group'),
  'groupName': ?group,
};

/// `GET /schedule?groupId=g-kn21&academicYear=2026-2027&semesterNumber=3`.
Map<String, dynamic> groupScheduleJson() => {
  'hasWorkingCurriculum': true,
  'workingCurriculumId': 'wc-1',
  'warnings': <Object>[],
  'schedule': {
    'id': 's-1',
    'groupId': 'g-kn21',
    'groupName': 'КН-21',
    'workingCurriculumId': 'wc-1',
    'academicYear': '2026-2027',
    'semesterNumber': 3,
    'status': 'PUBLISHED',
    'generatedAt': '2026-08-20T10:00:00.000Z',
    'shift': 1,
    'homeroomDayOfWeek': 3,
    'undoAvailableAt': null,
    'period': {
      'validFrom': '2026-09-01',
      'validTo': '2026-12-27',
      'weeks': 17,
      'teachingWeeks': 16,
      'isCustom': false,
    },
    'entries': [
      _entry(id: 'e2', day: 2, slot: 2, subject: 'Бази даних', type: 'LAB', subgroup: 1),
      _entry(id: 'e1', day: 2, slot: 1, subject: 'Вища математика'),
      _entry(
        id: 'e3',
        day: 2,
        slot: 3,
        subject: 'Англійська мова',
        type: 'PRACTICE',
        parity: 'ODD',
        teacher: 'Бондар І. В.',
      ),
      _entry(id: 'e4', day: 4, slot: 1, subject: 'Фізкультура', type: 'PRACTICE', room: null),
    ],
  },
};

/// `GET /schedule/by-teacher/t-melnyk?academicYear=2026-2027&semesterNumber=1`.
List<Map<String, dynamic>> teacherScheduleJson() => [
  _entry(id: 'te1', day: 2, slot: 1, subject: 'Вища математика', group: 'КН-21'),
  _entry(id: 'te2', day: 3, slot: 2, subject: 'Вища математика', group: 'ЕК-31'),
];

/// `GET /staff` (`StaffView` для не-керівництва — без ПДн).
const staffJson = [
  {
    'id': 't-bondar',
    'lastName': 'Бондар',
    'firstName': 'Ірина',
    'middleName': 'Василівна',
    'positionName': 'Викладач',
    'isActive': true,
  },
  {
    'id': 't-melnyk',
    'lastName': 'Мельник',
    'firstName': 'Андрій',
    'middleName': 'Степанович',
    'positionName': 'Викладач',
    'isActive': true,
  },
  {
    'id': 't-old',
    'lastName': 'Звільнений',
    'firstName': 'Петро',
    'middleName': null,
    'positionName': 'Викладач',
    'isActive': false,
  },
];

Map<String, dynamic> _group(
  String id,
  String name, {
  Map<String, dynamic>? curator,
  String? archivedAt,
  int students = 25,
  int? course = 2,
}) => {
  'id': id,
  'name': name,
  'curatorId': curator?['id'],
  'archivedAt': archivedAt,
  'shift': 1,
  'createdAt': '2025-08-01T00:00:00.000Z',
  'updatedAt': '2026-08-01T00:00:00.000Z',
  'curator': curator,
  'course': course,
  'courseId': course,
  'facultyName': 'Відділення ІТ',
  'educationFormName': 'Денна',
  'educationFormId': 1,
  'qualificationGroupName': 'Фаховий молодший бакалавр',
  'fullSpecialityName': '121 Інженерія програмного забезпечення',
  'studyProgramName': 'Інженерія програмного забезпечення',
  'studentsCount': students,
  'modifyDate': '2026-09-01T00:00:00.000Z',
};

const _melnyk = {
  'id': 't-melnyk',
  'firstName': 'Андрій',
  'lastName': 'Мельник',
  'middleName': 'Степанович',
  'positionName': 'Викладач',
};

/// `GET /groups`.
List<Map<String, dynamic>> groupsJson() => [
  _group('g-ek31', 'ЕК-31', course: 3, students: 20),
  _group('g-kn21', 'КН-21', curator: _melnyk),
  _group('g-kn11', 'КН-11', archivedAt: '2026-07-01T00:00:00.000Z', students: 0),
];

/// `GET /groups/g-kn21`.
Map<String, dynamic> groupDetailsJson() => {
  ..._group('g-kn21', 'КН-21', curator: _melnyk, students: 2),
  'students': [
    {
      'id': 's-koval',
      'personFIO': 'Коваль Олена Вікторівна',
      'groupName': 'КН-21',
      'courseId': 2,
      'courseName': '2 курс',
      'userId': 'u-koval',
    },
    {
      'id': 's-tkach',
      'personFIO': 'Ткач Іван Петрович',
      'groupName': 'КН-21',
      'courseId': 2,
      'courseName': '2 курс',
      'userId': null,
    },
  ],
};

Map<String, dynamic> _student(
  String id,
  String fio, {
  String? group = 'КН-21',
  String? userId,
  String? expel,
  String? end = '2028-06-30T00:00:00.000Z',
}) => {
  'id': id,
  'userId': userId,
  'personId': 1,
  'educationId': 2,
  'personFIO': fio,
  'birthday': '2008-03-15T00:00:00.000Z',
  'personSexName': 'Жіноча',
  'licenseYear': 2025,
  'educationDateBegin': '2025-09-01T00:00:00.000Z',
  'educationDateEnd': end,
  'facultyName': 'Відділення ІТ',
  'qualificationGroupName': 'Фаховий молодший бакалавр',
  'educationFormId': 1,
  'educationFormName': 'Денна',
  'isDualForm': false,
  'isSecondHigher': false,
  'isShortTerm': false,
  'fullSpecialityName': '121 Інженерія програмного забезпечення',
  'studyProgramName': 'Інженерія програмного забезпечення',
  'professionInfo': null,
  'courseId': 2,
  'courseName': '2 курс',
  'groupName': group,
  'expelEducationTypeName': expel,
  'academicLeaveTypeName': null,
  'foreignTypeName': null,
  'budgetTransferCategoryName': null,
  'createdAt': '2025-08-01T00:00:00.000Z',
  'modifyDate': '2026-09-01T00:00:00.000Z',
};

/// `GET /students?status=all`.
List<Map<String, dynamic>> studentsJson() => [
  _student('s-koval', 'Коваль Олена Вікторівна', userId: 'u-koval'),
  _student('s-tkach', 'Ткач Іван Петрович'),
  _student('s-old', 'Шевчук Марія Іванівна', expel: 'За власним бажанням'),
];

/// `GET /classrooms` (`include: { teacher: true }`).
List<Map<String, dynamic>> classroomsJson() => [
  {
    'id': 'c-305',
    'number': '305',
    'name': 'Лабораторія програмування',
    'photos': [
      {'url': '/classrooms/photos/f2', 'googleFileId': 'f2', 'order': 1},
      {'url': '/classrooms/photos/f1', 'googleFileId': 'f1', 'order': 0},
    ],
    'capacity': 24,
    'type': 'COMPUTER',
    'passportGoogleFileId': 'p1',
    'passportUrl': 'https://drive.google.com/file/d/p1',
    'teacherId': 't-melnyk',
    'teacher': {..._melnyk, 'userId': 'u-melnyk'},
    'createdAt': '2025-08-01T00:00:00.000Z',
    'updatedAt': '2026-08-01T00:00:00.000Z',
  },
  {
    'id': 'c-6a',
    'number': '№6а',
    'name': 'Кабінет історії',
    'photos': <Object>[],
    'capacity': null,
    'type': null,
    'passportGoogleFileId': null,
    'passportUrl': null,
    'teacherId': null,
    'teacher': null,
    'createdAt': '2025-08-01T00:00:00.000Z',
    'updatedAt': '2026-08-01T00:00:00.000Z',
  },
];

/// `GET /attendance/grid/options?academicYear=2026-2027`.
const journalOptionsJson = [
  {
    'groupId': 'g-kn21',
    'groupName': 'КН-21',
    'componentTermId': 'ct-math',
    'subjectName': 'Вища математика',
    'componentCode': 'ОК 5',
    'academicYear': '2026-2027',
    'semesterNumber': 3,
    'sessionCount': 12,
    'isOwn': true,
  },
  {
    'groupId': 'g-kn21',
    'groupName': 'КН-21',
    'componentTermId': 'ct-eng',
    'subjectName': 'Англійська мова',
    'componentCode': 'ОК 2',
    'academicYear': '2026-2027',
    'semesterNumber': 3,
    'sessionCount': 8,
    'isOwn': false,
  },
  {
    'groupId': 'g-ek31',
    'groupName': 'ЕК-31',
    'componentTermId': 'ct-econ',
    'subjectName': 'Економіка',
    'componentCode': null,
    'academicYear': '2026-2027',
    'semesterNumber': 6,
    'sessionCount': 1,
    'isOwn': true,
  },
];

/// `GET /attendance/summary?componentTermId=ct-math&groupId=g-kn21&…`.
const disciplineSummaryJson = {
  'componentTermId': 'ct-math',
  'subjectName': 'Вища математика',
  'students': [
    {
      'studentId': 's-koval',
      'fullName': 'Коваль Олена Вікторівна',
      'totalLessons': 12,
      'attended': 11,
      'late': 1,
      'absent': 0,
      'excused': 0,
      'attendancePercent': 100,
      'averageGrade': 10.5,
    },
    {
      'studentId': 's-tkach',
      'fullName': 'Ткач Іван Петрович',
      'totalLessons': 12,
      'attended': 6,
      'late': 0,
      'absent': 4,
      'excused': 2,
      'attendancePercent': 50,
      'averageGrade': null,
    },
  ],
};

/// `GET /teacher-load/my?academicYear=2026-2027` (`MyTeacherLoadDto`).
Map<String, dynamic> teacherLoadJson() => {
  'teacher': {
    'id': 't-melnyk',
    'firstName': 'Андрій',
    'lastName': 'Мельник',
    'middleName': 'Степанович',
    'skillName': 'Спеціаліст вищої категорії',
    'positionName': 'Викладач',
    'departmentName': 'Відділення ІТ',
    'rate': 1,
  },
  'academicYear': '2026-2027',
  'totalTeachingHours': 754.5,
  'teachingHoursLimit': 720,
  'teachingHoursExceeded': true,
  'disciplineCount': 3,
  'diplomaQuota': 2,
  'diplomaHoursPlanned': 32,
  'diplomaHoursActual': 16,
  'diplomaReviewHours': 0,
  'plans': [
    {
      'workingCurriculumId': 'wc-1',
      'academicYear': '2026-2027',
      'label': "F3 Комп'ютерні науки (2026-2027)",
      'totalTeachingHours': 754.5,
      'components': [
        {
          'componentCode': 'ОК 5',
          'componentName': 'Вища математика',
          'semesterNumber': 3,
          'groupCount': 2,
          'studentCount': 45,
          'hoursPerGroup': {
            'lecture': 30,
            'practicalLab': 40,
            'seminar': 0,
            'independent': 0,
            'examPrep': 2,
          },
          'totalHours': {
            'lecture': 30,
            'practicalLab': 80,
            'seminar': 0,
            'independent': 0,
            'examPrep': 4,
            'controlAndExam': 4.5,
            'practiceSupervision': 0,
            'courseWorkSupervision': 0,
            'diplomaCommittee': 0,
            'courseWorkDefense': 0,
            'normControl': 0,
            'subtotal': 118.5,
          },
        },
      ],
    },
  ],
};
