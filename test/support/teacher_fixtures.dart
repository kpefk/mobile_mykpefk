/// Відповіді бекенду для викладача (за DTO `src/attendance/dto/attendance.dto.ts`,
/// `src/group-leader/*.service.ts`, `src/schedule/dto/schedule-me.dto.ts`).
library;

/// `GET /auth/profile` викладача (`UserEntity`).
const teacherProfileJson = <String, dynamic>{
  'id': 'a7e1c0de-0000-4000-8000-000000000002',
  'email': 'a.melnyk@kpefk.com.ua',
  'role': 'TEACHER',
  'isTwoFactorEnabled': false,
  'twoFactorMethod': 'NONE',
  'isFirstLogin': false,
  'isActive': true,
  'student': null,
  'teacher': {
    'id': 't-melnyk',
    'lastName': 'Мельник',
    'firstName': 'Андрій',
    'middleName': 'Степанович',
    'positionName': 'Викладач',
    'photoUrl': null,
  },
};

Map<String, dynamic> _teacherLesson(
  String entryId,
  int slot,
  String start,
  String end,
  String subject,
  String type,
  String group, {
  bool substitute = false,
  Map<String, dynamic>? change,
}) => {
  'entryId': entryId,
  'date': '2026-12-08',
  'slotNumber': slot,
  'startsAt': start,
  'endsAt': end,
  'subjectName': subject,
  'componentCode': null,
  'lessonType': type,
  'groupId': 'g-$group',
  'groupName': group,
  'subgroupNumber': null,
  'teacher': {'id': 't-melnyk', 'shortName': 'Мельник А. С.'},
  'classroom': {'id': 'r-305', 'number': '305', 'name': '305'},
  'onlineUrl': null,
  'status': 'SCHEDULED',
  'change': change,
  'isSubstitute': substitute,
};

/// `GET /schedule/me` викладача (тиждень 7–13 грудня 2026).
Map<String, dynamic> teacherWeekJson() => {
  'from': '2026-12-07',
  'to': '2026-12-13',
  'days': [
    {'date': '2026-12-07', 'dayOfWeek': 1, 'lessons': <Object>[]},
    {
      'date': '2026-12-08',
      'dayOfWeek': 2,
      'lessons': [
        _teacherLesson('te1', 1, '08:30', '09:50', 'Бази даних', 'LECTURE', 'КН-31'),
        _teacherLesson('te2', 2, '10:00', '11:20', 'Програмування', 'LAB', 'КН-21'),
        _teacherLesson(
          'te3',
          3,
          '11:50',
          '13:10',
          'Програмування',
          'LAB',
          'КН-22',
          substitute: true,
          change: {
            'type': 'TEACHER_CHANGE',
            'before': {
              'date': '2026-12-08',
              'slotNumber': 3,
              'teacher': {'id': 't-tkachuk', 'shortName': 'Ткачук М. І.'},
              'classroom': {'id': 'r-305', 'number': '305', 'name': '305'},
            },
            'after': {
              'date': '2026-12-08',
              'slotNumber': 3,
              'teacher': {'id': 't-melnyk', 'shortName': 'Мельник А. С.'},
              'classroom': {'id': 'r-305', 'number': '305', 'name': '305'},
            },
            'reason': 'Лікарняний викладача',
          },
        ),
      ],
    },
    for (var d = 9; d <= 13; d++)
      {
        'date': '2026-12-${d.toString().padLeft(2, '0')}',
        'dayOfWeek': d - 6,
        'lessons': <Object>[],
      },
  ],
};

/// `GET /attendance/lessons?date=2026-12-08` (`LessonSlotDto[]`).
const teacherLessonsJson = <Object>[
  {
    'scheduleEntryId': '11111111-1111-4111-8111-111111111111',
    'groupId': 'g-КН-31',
    'groupName': 'КН-31',
    'curriculumComponentTermId': 'ct-db',
    'componentCode': 'ПП 05',
    'subjectName': 'Бази даних',
    'slotNumber': 1,
    'startTime': '08:30',
    'endTime': '09:50',
    'subgroupNumber': null,
    'classroomNumber': '302',
    'isSubstituteTeacher': false,
    'hasSession': true,
    'sessionId': 's-db',
    'topic': 'Нормалізація',
  },
  {
    'scheduleEntryId': '22222222-2222-4222-8222-222222222222',
    'groupId': 'g-КН-21',
    'groupName': 'КН-21',
    'curriculumComponentTermId': 'ct-prog',
    'componentCode': 'ПП 01',
    'subjectName': 'Програмування',
    'slotNumber': 2,
    'startTime': '10:00',
    'endTime': '11:20',
    'subgroupNumber': 1,
    'classroomNumber': '305',
    'isSubstituteTeacher': false,
    'hasSession': false,
    'sessionId': null,
    'topic': null,
  },
];

/// `POST /attendance/sessions` → `LessonSessionDto`.
Map<String, dynamic> lessonSessionJson() => {
  'id': 's-prog',
  'date': '2026-12-08',
  'academicYear': '2026-2027',
  'semesterNumber': 3,
  'groupId': 'g-КН-21',
  'groupName': 'КН-21',
  'curriculumComponentTermId': 'ct-prog',
  'subjectName': 'Програмування',
  'componentCode': 'ПП 01',
  'slotNumber': 2,
  'startTime': '10:00',
  'endTime': '11:20',
  'subgroupNumber': 1,
  'lessonType': 'LAB',
  'topic': null,
  'teacherId': 't-melnyk',
  'canEdit': true,
  'canCarryOver': false,
  'gradeMax': 5,
  'rows': [
    {
      'studentId': 'st-1',
      'fullName': 'Бондаренко Марія',
      'userId': 'u-1',
      'status': 'PRESENT',
      'grade': 5,
      'comment': 'Відповідала біля дошки',
      'madeUp': false,
    },
    {
      'studentId': 'st-2',
      'fullName': 'Гнатюк Олександр',
      'userId': null,
      'status': 'ABSENT',
      'grade': null,
      'comment': null,
      'madeUp': false,
    },
    {
      'studentId': 'st-3',
      'fullName': 'Лисенко Дмитро',
      'userId': 'u-3',
      'status': 'EXCUSED',
      'grade': null,
      'comment': null,
      'madeUp': true,
    },
  ],
};

/// `GET /group-leader/my-groups`.
const myGroupsJson = <Object>[
  {
    'id': 'g-КН-21',
    'name': 'КН-21',
    'studentCount': 24,
    'speciality': '121 Інженерія програмного забезпечення',
    'courseName': '2 курс',
    'educationForm': 'Денна',
    'access': 'CURATOR',
    'attendance': {
      'present': 270,
      'late': 3,
      'absent': 27,
      'total': 300,
      'rate': 0.91,
      'sessions': 42,
    },
  },
];

/// `GET /group-leader/:groupId/students` (контакти батьків застосунок ігнорує).
const groupStudentsJson = <String, dynamic>{
  'id': 'g-КН-21',
  'name': 'КН-21',
  'studentCount': 3,
  'students': [
    {
      'id': 'st-1',
      'fullName': 'Бондаренко Марія',
      'email': 'm.bondarenko@kpefk.com.ua',
      'birthday': '2009-02-11T00:00:00.000Z',
      'courseName': '2 курс',
      'groupName': 'КН-21',
      'educationFormName': 'Денна',
      'personEducationPaymentTypeName': 'Бюджет',
      'hasParentInfo': true,
      'parentInfo': {'motherFullName': 'Бондаренко Олена', 'motherPhone': '0501112233'},
    },
    {
      'id': 'st-2',
      'fullName': 'Захарчук Богдан',
      'email': null,
      'birthday': null,
      'courseName': '2 курс',
      'groupName': 'КН-21',
      'educationFormName': 'Денна',
      'personEducationPaymentTypeName': 'Контракт',
      'hasParentInfo': false,
      'parentInfo': null,
    },
    {
      'id': 'st-3',
      'fullName': 'Кравчук Софія',
      'email': 's.kravchuk@kpefk.com.ua',
      'birthday': null,
      'courseName': '2 курс',
      'groupName': 'КН-21',
      'educationFormName': 'Денна',
      'personEducationPaymentTypeName': 'Бюджет',
      'hasParentInfo': false,
      'parentInfo': null,
    },
  ],
};

/// `GET /group-leader/:groupId/attendance` (`GroupAttendanceDto`).
const groupAttendanceJson = <String, dynamic>{
  'groupId': 'g-КН-21',
  'academicYear': '2026-2027',
  'month': null,
  'sessions': 42,
  'totals': {'present': 80, 'late': 2, 'absent': 18, 'total': 100, 'rate': 0.82},
  'students': [
    {'studentId': 'st-1', 'present': 49, 'late': 0, 'absent': 1, 'total': 50, 'rate': 0.98},
    {'studentId': 'st-2', 'present': 30, 'late': 2, 'absent': 18, 'total': 50, 'rate': 0.64},
  ],
  'subjects': [
    {'subjectName': 'Програмування', 'sessions': 20, 'present': 45, 'late': 1, 'absent': 4, 'total': 50, 'rate': 0.92},
    {'subjectName': 'Фізична культура', 'sessions': 22, 'present': 35, 'late': 1, 'absent': 14, 'total': 50, 'rate': 0.72},
  ],
  'months': [
    {'month': '2026-09', 'present': 40, 'late': 1, 'absent': 9, 'total': 50, 'rate': 0.82},
  ],
};
