/// Відповіді `src/admin` бекенду (`AdminDashboardStatsDto`, `UserEntity`
/// з `ADMIN_USER_INCLUDE`; `password`/`totpSecret` виключені серіалізатором).
library;

const adminStatsJson = <String, dynamic>{
  'users': {
    'total': 1284,
    'active': 1190,
    'inactive': 94,
    'neverLoggedIn': 56,
    'byRole': {
      'STUDENT': 1046,
      'TEACHER': 74,
      'SCHEDULE_DISPATCHER': 2,
      'HEAD_OF_DEPARTMENT': 6,
      'DEPUTY_DIRECTOR': 3,
      'DIRECTOR': 1,
      'ADMINISTRATOR': 2,
    },
  },
  'students': {'total': 1112, 'studying': 1046, 'withAccount': 983},
  'teachers': {'total': 95, 'active': 87, 'withAccount': 74},
  'groups': {'total': 60, 'active': 42, 'archived': 18, 'withoutCurator': 3},
  'setup': {
    'university': 1,
    'classrooms': 48,
    'specialties': 6,
    'educationalPrograms': 9,
    'publishedCurriculumVersions': 12,
    'groupCurriculumAssignments': 40,
    'workingCurricula': 38,
    'confirmedTeacherLoad': 410,
    'publishedSchedules': 42,
  },
};

Map<String, dynamic> adminUserJson({
  required String id,
  required String email,
  String role = 'STUDENT',
  bool isActive = true,
  bool isFirstLogin = false,
  String twoFactorMethod = 'NONE',
  String? studentName,
  String? groupName,
  Map<String, dynamic>? teacher,
  List<Map<String, dynamic>> specialties = const [],
  String updatedAt = '2026-11-12T09:30:00.000Z',
}) => {
  'id': id,
  'email': email,
  'role': role,
  'isTwoFactorEnabled': twoFactorMethod != 'NONE',
  'twoFactorMethod': twoFactorMethod,
  'totpVerifiedAt': null,
  'isFirstLogin': isFirstLogin,
  'isActive': isActive,
  'student': studentName == null
      ? null
      : {'personFIO': studentName, 'groupName': groupName},
  'teacher': teacher,
  'supervisedSpecialties': specialties,
  'createdAt': '2025-09-01T08:00:00.000Z',
  'updatedAt': updatedAt,
};

/// `GET /admin/unlinked-students` (`select: id, personFIO, groupName, courseName`).
const unlinkedStudentsJson = <Map<String, dynamic>>[
  {
    'id': '5a1b2c3d-0000-4000-8000-000000000001',
    'personFIO': 'Бойко Дмитро Олегович',
    'groupName': 'КН-11',
    'courseName': '1 курс',
  },
  {
    'id': '5a1b2c3d-0000-4000-8000-000000000002',
    'personFIO': 'Гуменюк Софія Андріївна',
    'groupName': null,
    'courseName': null,
  },
];

/// `GET /admin/unlinked-teachers`.
const unlinkedTeachersJson = <Map<String, dynamic>>[
  {
    'id': '7e1b2c3d-0000-4000-8000-000000000001',
    'lastName': 'Гнатюк',
    'firstName': 'Ірина',
    'middleName': null,
    'positionName': 'Викладач',
  },
];

List<Map<String, dynamic>> adminUsersJson() => [
  adminUserJson(
    id: 'u-melnyk',
    email: 'a.melnyk@kpefk.com.ua',
    role: 'TEACHER',
    twoFactorMethod: 'TOTP',
    teacher: {
      'id': 't-melnyk',
      'lastName': 'Мельник',
      'firstName': 'Андрій',
      'middleName': 'Сергійович',
      'positionName': 'Викладач',
    },
  ),
  adminUserJson(
    id: 'u-koval',
    email: 'o.koval@kpefk.com.ua',
    studentName: 'Коваль Олена Вікторівна',
    groupName: 'КН-21',
  ),
  adminUserJson(
    id: 'u-tkachuk',
    email: 'v.tkachuk@kpefk.com.ua',
    role: 'ADMINISTRATOR',
  ),
  adminUserJson(
    id: 'u-oliinyk',
    email: 't.oliinyk@kpefk.com.ua',
    isActive: false,
    studentName: 'Олійник Тарас Петрович',
    groupName: 'КН-31',
  ),
  adminUserJson(
    id: 'u-head',
    email: 'head@kpefk.com.ua',
    role: 'HEAD_OF_DEPARTMENT',
    isFirstLogin: true,
    specialties: [
      {'id': 'sp1', 'code': '121', 'name': 'Інженерія програмного забезпечення'},
    ],
  ),
];
