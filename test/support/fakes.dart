import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:mobile_mykpefk/core/api/api_exception.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:mobile_mykpefk/app/theme_mode.dart';
import 'package:mobile_mykpefk/core/utils/clock.dart';
import 'package:mobile_mykpefk/features/auth/application/session_controller.dart';
import 'package:mobile_mykpefk/features/auth/domain/app_user.dart';
import 'package:mobile_mykpefk/features/grades/data/journal_repository.dart';
import 'package:mobile_mykpefk/features/grades/domain/my_journal.dart';
import 'package:mobile_mykpefk/features/profile/data/profile_repository.dart';
import 'package:mobile_mykpefk/features/profile/domain/profile.dart';
import 'package:mobile_mykpefk/features/schedule/data/schedule_repository.dart';
import 'package:mobile_mykpefk/features/schedule/domain/schedule.dart';
import 'package:mobile_mykpefk/features/surveys/data/surveys_repository.dart';
import 'package:mobile_mykpefk/features/surveys/domain/survey.dart';

import 'package:mobile_mykpefk/features/group/data/group_repository.dart';
import 'package:mobile_mykpefk/features/group/domain/group.dart';
import 'package:mobile_mykpefk/features/journal/data/journal_session_repository.dart';
import 'package:mobile_mykpefk/features/journal/domain/lesson_session.dart';

import 'package:mobile_mykpefk/features/admin/data/admin_repository.dart';
import 'package:mobile_mykpefk/features/admin/domain/admin_models.dart';
import 'package:mobile_mykpefk/features/admin/domain/user_forms.dart';

import 'package:mobile_mykpefk/features/notifications/data/notifications_repository.dart';
import 'package:mobile_mykpefk/features/notifications/domain/app_notification.dart';

import 'package:mobile_mykpefk/features/security/data/security_repository.dart';
import 'package:mobile_mykpefk/features/security/domain/two_factor.dart';

import 'package:mobile_mykpefk/features/classrooms/data/classrooms_repository.dart';
import 'package:mobile_mykpefk/features/classrooms/domain/classroom.dart';
import 'package:mobile_mykpefk/features/disciplines/data/disciplines_repository.dart';
import 'package:mobile_mykpefk/features/disciplines/domain/discipline_summary.dart';
import 'package:mobile_mykpefk/features/electives/data/electives_repository.dart';
import 'package:mobile_mykpefk/features/electives/domain/elective.dart';
import 'package:mobile_mykpefk/features/groups/data/groups_repository.dart';
import 'package:mobile_mykpefk/features/groups/domain/college_group.dart';
import 'package:mobile_mykpefk/features/students/data/students_repository.dart';
import 'package:mobile_mykpefk/features/students/domain/student_record.dart';
import 'package:mobile_mykpefk/features/teacher_load/data/teacher_load_repository.dart';
import 'package:mobile_mykpefk/features/teacher_load/domain/teacher_load.dart';
import 'package:mobile_mykpefk/features/timetable/data/timetable_repository.dart';
import 'package:mobile_mykpefk/features/timetable/domain/timetable.dart';

import 'admin_fixtures.dart';
import 'office_fixtures.dart';
import 'student_fixtures.dart';
import 'notification_fixtures.dart';
import 'fixtures.dart';
import 'teacher_fixtures.dart';

/// Вівторок, 8 грудня 2026, 9:00 — під час 1-ї пари з [weekScheduleJson].
final fixedNow = DateTime(2026, 12, 8, 9);

/// `/notifications/*` у пам'яті: курсорні сторінки, прочитання, налаштування.
class FakeNotificationsRepository extends NotificationsRepository {
  FakeNotificationsRepository({this.unavailable = false}) : super(Dio());

  /// Сервер без модуля сповіщень (production `main`).
  final bool unavailable;
  Object? readError;
  Object? prefsError;
  final listCalls = <String?>[];
  late final List<Map<String, dynamic>> _items = allNotifications();
  Map<String, dynamic> _prefs = Map.of(preferencesJson);

  void _check() {
    if (unavailable) throw const NotificationsUnavailableException();
  }

  int get _unread => _items.where((n) => n['readAt'] == null).length;

  @override
  Future<NotificationPage> list({
    String? cursor,
    NotificationCategory? category,
    int limit = 20,
  }) async {
    _check();
    listCalls.add(cursor);
    final filtered = [
      for (final n in _items)
        if (category == null || n['category'] == category.name) n,
    ];
    var start = 0;
    if (cursor != null) {
      start = filtered.indexWhere((n) => n['id'] == cursor) + 1;
    }
    final page = filtered.skip(start).take(limit + 1).toList();
    final hasMore = page.length > limit;
    final items = hasMore ? page.sublist(0, limit) : page;
    return NotificationPage.fromJson({
      'items': items,
      'nextCursor': hasMore ? items.last['id'] : null,
      'unreadCount': _unread,
    });
  }

  @override
  Future<int> unreadCount() async {
    _check();
    return _unread;
  }

  @override
  Future<void> markRead(String id) async {
    read.add(id);
    if (readError != null) throw readError!;
    _items.firstWhere((n) => n['id'] == id)['readAt'] = '2026-12-08T08:00:00.000Z';
  }

  @override
  Future<int> markAllRead() async {
    if (readError != null) throw readError!;
    final n = _unread;
    for (final i in _items) {
      i['readAt'] ??= '2026-12-08T08:00:00.000Z';
    }
    return n;
  }

  final devices = <String>[];
  final removed = <String>[];
  final read = <String>[];

  @override
  Future<void> registerDevice({
    required String token,
    required String platform,
    String? appVersion,
  }) async {
    _check();
    devices.add('$platform:$token:$appVersion');
  }

  @override
  Future<void> removeDevice(String token) async {
    _check();
    removed.add(token);
  }

  @override
  Future<NotificationPreferences> preferences() async {
    _check();
    return NotificationPreferences.fromJson(_prefs);
  }

  @override
  Future<NotificationPreferences> updatePreferences(
    Map<String, Object> patch,
  ) async {
    if (prefsError != null) throw prefsError!;
    _prefs = {..._prefs, ...patch};
    return NotificationPreferences.fromJson(_prefs);
  }
}

const testAdmin = AppUser(
  id: 'u-tkachuk',
  email: 'v.tkachuk@kpefk.com.ua',
  role: UserRole.administrator,
);

/// Адмін-API в пам'яті: дії змінюють стан, як бекенд.
class FakeAdminRepository extends AdminRepository {
  FakeAdminRepository({this.actionError}) : super(Dio());

  Object? actionError;
  final calls = <String>[];
  late final List<Map<String, dynamic>> _users = adminUsersJson();
  int userLoads = 0;

  @override
  Future<AdminStats> stats() async => AdminStats.fromJson(adminStatsJson);

  @override
  Future<List<AdminUser>> users() async => [
    for (final u in _users) AdminUser.fromJson(u),
  ];

  @override
  Future<AdminUser> user(String id) async {
    userLoads++;
    return AdminUser.fromJson(_users.firstWhere((u) => u['id'] == id));
  }

  Future<void> _act(String name, String id, void Function(Map<String, dynamic>) f) async {
    calls.add('$name:$id');
    if (actionError != null) throw actionError!;
    f(_users.firstWhere((u) => u['id'] == id));
  }

  @override
  Future<void> resetPassword(String id) =>
      _act('resetPassword', id, (u) => u['isFirstLogin'] = true);

  @override
  Future<void> resetTwoFactor(String id) => _act('resetTwoFactor', id, (u) {
    u['twoFactorMethod'] = 'NONE';
    u['isTwoFactorEnabled'] = false;
  });

  @override
  Future<void> deactivate(String id) =>
      _act('deactivate', id, (u) => u['isActive'] = false);

  @override
  Future<void> activate(String id) =>
      _act('activate', id, (u) => u['isActive'] = true);

  /// Тіла запитів створення/оновлення (перевірка форм).
  final created = <Map<String, Object>>[];
  final patches = <Map<String, Object>>[];
  final teacherLinks = <String?>[];

  @override
  Future<AdminUser> createUser(Map<String, Object> body) async {
    calls.add('create:${body['email']}');
    if (actionError != null) throw actionError!;
    created.add(body);
    final json = adminUserJson(
      id: 'u-new',
      email: body['email']! as String,
      role: body['role']! as String,
      isFirstLogin: true,
    );
    _users.insert(0, json);
    return AdminUser.fromJson(json);
  }

  @override
  Future<AdminUser> updateUser(String id, Map<String, Object> patch) async {
    calls.add('update:$id');
    if (actionError != null) throw actionError!;
    patches.add(patch);
    final u = _users.firstWhere((u) => u['id'] == id)..addAll(patch);
    return AdminUser.fromJson(u);
  }

  @override
  Future<AdminUser> linkTeacher(String id, String? teacherId) async {
    calls.add('linkTeacher:$id:$teacherId');
    if (actionError != null) throw actionError!;
    teacherLinks.add(teacherId);
    final u = _users.firstWhere((u) => u['id'] == id);
    u['teacher'] = teacherId == null
        ? null
        : {
            'id': teacherId,
            'lastName': 'Гнатюк',
            'firstName': 'Ірина',
            'middleName': null,
            'positionName': 'Викладач',
          };
    return AdminUser.fromJson(u);
  }

  @override
  Future<List<UnlinkedStudent>> unlinkedStudents() async => [
    for (final s in unlinkedStudentsJson) UnlinkedStudent.fromJson(s),
  ];

  @override
  Future<List<UnlinkedTeacher>> unlinkedTeachers() async => [
    for (final t in unlinkedTeachersJson) UnlinkedTeacher.fromJson(t),
  ];
}

const testTeacher = AppUser(
  id: 'a7e1c0de-0000-4000-8000-000000000002',
  email: 'a.melnyk@kpefk.com.ua',
  role: UserRole.teacher,
  fullName: 'Мельник Андрій Степанович',
);

const testStudent = AppUser(
  id: 'b3d1c0de-0000-4000-8000-000000000001',
  email: 'o.koval@kpefk.com.ua',
  role: UserRole.student,
  fullName: 'Коваль Олена Вікторівна',
  groupName: 'КН-21',
);

class FakeSession extends SessionController {
  FakeSession(this.user);

  final AppUser? user;
  int logouts = 0;

  @override
  Future<AppUser?> build() async => user;

  @override
  Future<void> logout() async {
    logouts++;
    state = const AsyncData(null);
  }

  int reloads = 0;

  @override
  Future<void> reload() async => reloads++;
}

class FakeProfileRepository extends ProfileRepository {
  FakeProfileRepository([this.json = studentProfileJson]) : super(Dio());

  final Map<String, dynamic> json;

  @override
  Future<Profile> fetch() async => Profile.fromJson(json);
}

class FakeScheduleRepository extends ScheduleRepository {
  FakeScheduleRepository({this.error, this.teacher = false}) : super(Dio());

  final Object? error;
  final bool teacher;

  @override
  Future<MySchedule> fetch(DateTime from, DateTime to) async {
    if (error != null) throw error!;
    return MySchedule.fromJson(teacher ? teacherWeekJson() : weekScheduleJson());
  }
}

/// Журнал викладача в пам'яті: зберігає тіло останнього запиту.
class FakeJournalSessionRepository extends JournalSessionRepository {
  FakeJournalSessionRepository({this.saveError}) : super(Dio());

  /// Помилка для `saveRecords` (перевірка відкату).
  Object? saveError;
  Map<String, dynamic>? lastRecords;
  String? lastTopic;
  int opened = 0;

  @override
  Future<List<LessonSlot>> lessons(DateTime date) async => [
    for (final l in teacherLessonsJson)
      LessonSlot.fromJson(Map<String, dynamic>.from(l as Map)),
  ];

  @override
  Future<LessonSession> open(String scheduleEntryId, DateTime date) async {
    opened++;
    return LessonSession.fromJson(lessonSessionJson());
  }

  @override
  Future<LessonSession> updateTopic(String sessionId, String topic) async {
    lastTopic = topic;
    return LessonSession.fromJson({...lessonSessionJson(), 'topic': topic});
  }

  @override
  Future<LessonSession> saveRecords(
    String sessionId,
    Map<String, dynamic> body,
  ) async {
    if (saveError != null) throw saveError!;
    lastRecords = body;
    final json = lessonSessionJson();
    json['topic'] = lastTopic;
    json['rows'] = [
      for (final r in body['records'] as List)
        {
          ...(json['rows'] as List).cast<Map<String, dynamic>>().firstWhere(
            (x) => x['studentId'] == (r as Map)['studentId'],
          ),
          'status': (r as Map)['status'],
          'grade': r['grade'],
        },
    ];
    return LessonSession.fromJson(json);
  }
}

class FakeGroupRepository extends GroupRepository {
  FakeGroupRepository({this.curator = true}) : super(Dio());

  final bool curator;

  @override
  Future<List<MyGroup>> myGroups() async => curator
      ? [
          for (final g in myGroupsJson)
            MyGroup.fromJson(Map<String, dynamic>.from(g as Map)),
        ]
      : const [];

  @override
  Future<List<GroupStudent>> students(String groupId) async => [
    for (final s in groupStudentsJson['students'] as List)
      GroupStudent.fromJson(Map<String, dynamic>.from(s as Map)),
  ];

  @override
  Future<GroupAttendance> attendance(String groupId) async =>
      GroupAttendance.fromJson(groupAttendanceJson);
}

class FakeJournalRepository extends JournalRepository {
  FakeJournalRepository() : super(Dio());

  @override
  Future<MyJournal> fetch(String academicYear) async =>
      MyJournal.fromJson(myJournalJson());
}

class FakeSurveysRepository extends SurveysRepository {
  FakeSurveysRepository({this.submitError}) : super(Dio());

  Object? submitError;
  final submitted = <String, Map<String, dynamic>>{};
  late final List<Map<String, dynamic>> _surveys = mySurveysJson();

  @override
  Future<int> pendingCount() async => SurveysRepository.countPending(surveysJson);

  @override
  Future<List<Survey>> list() async => [
    for (final s in _surveys) Survey.fromJson(s),
  ];

  @override
  Future<void> submit(String surveyId, Map<String, dynamic> body) async {
    if (submitError != null) throw submitError!;
    submitted[surveyId] = body;
    _surveys.firstWhere((s) => s['id'] == surveyId)['completed'] = true;
  }
}

/// `/auth/2fa/*` і `/users/profile/*` у пам'яті.
class FakeSecurityRepository extends SecurityRepository {
  FakeSecurityRepository({this.method = 'NONE', this.error}) : super(Dio());

  String method;

  /// Помилка для дій (не для статусу).
  Object? error;
  final calls = <String>[];

  Future<void> _act(String call) async {
    calls.add(call);
    if (error != null) throw error!;
  }

  @override
  Future<TwoFactorStatus> status() async => TwoFactorStatus.fromJson({
    'method': method,
    'totpVerified': method == 'TOTP',
    'email': 'ol***@kpefk.com.ua',
  });

  @override
  Future<TotpSetup> startTotp() async {
    calls.add('startTotp');
    return TotpSetup.fromJson({
      'secret': 'JBSWY3DPEHPK3PXP',
      'otpauthUrl': 'otpauth://totp/MyKPEFK:o.koval%40kpefk.com.ua?secret=JBSWY3DPEHPK3PXP',
      'qrCodeDataUrl': 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
    });
  }

  @override
  Future<void> confirmTotp(String code) async {
    await _act('confirmTotp:$code');
    method = 'TOTP';
  }

  @override
  Future<void> disableTotp(String code) async {
    await _act('disableTotp:$code');
    method = 'NONE';
  }

  @override
  Future<void> enableEmail() async {
    await _act('enableEmail');
    method = 'EMAIL';
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String password,
  }) => _act('changePassword:$currentPassword>$password');

  @override
  Future<void> requestEmailChange({
    required String newEmail,
    required String password,
  }) => _act('requestEmailChange:$newEmail');
}

class FakeTimetableRepository extends TimetableRepository {
  FakeTimetableRepository() : super(Dio());

  final calls = <String>[];

  @override
  Future<List<TimetableGroup>> groups(String academicYear) async => [
    for (final g in eligibleGroupsJson) TimetableGroup.fromJson(g),
  ];

  @override
  Future<List<StaffMember>> staff() async => [
    for (final s in staffJson) StaffMember.fromJson(s),
  ];

  @override
  Future<GroupTimetableResult> group({
    required String groupId,
    required String academicYear,
    required int semesterNumber,
  }) async {
    calls.add('group:$groupId:$academicYear:$semesterNumber');
    return GroupTimetableResult.fromJson(groupScheduleJson());
  }

  @override
  Future<Timetable> teacher({
    required String teacherId,
    required String academicYear,
    required int term,
  }) async {
    calls.add('teacher:$teacherId:$academicYear:$term');
    return Timetable([
      for (final e in teacherScheduleJson()) TimetableEntry.fromJson(e),
    ]);
  }
}

class FakeGroupsRepository extends GroupsRepository {
  FakeGroupsRepository() : super(Dio());

  @override
  Future<List<CollegeGroup>> all() async => [
    for (final g in groupsJson()) CollegeGroup.fromJson(g),
  ];

  @override
  Future<CollegeGroup> byId(String id) async =>
      CollegeGroup.fromJson(groupDetailsJson());
}

class FakeStudentsRepository extends StudentsRepository {
  FakeStudentsRepository() : super(Dio());

  @override
  Future<List<StudentRecord>> all() async => [
    for (final s in studentsJson()) StudentRecord.fromJson(s),
  ];
}

/// PNG 1×1 — «фото» кабінету в тестах.
final testPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

class FakeClassroomsRepository extends ClassroomsRepository {
  FakeClassroomsRepository({this.hasMine = true, this.brokenPhotos = const {}})
    : super(Dio());

  final bool hasMine;

  /// `fileId`, для яких проксі відповідає помилкою.
  final Set<String> brokenPhotos;

  /// Запити фото за `fileId` (перевірка кешу).
  final photoCalls = <String>[];

  @override
  Future<Uint8List> photo(String googleFileId) async {
    photoCalls.add(googleFileId);
    if (brokenPhotos.contains(googleFileId)) {
      throw const ApiException('Не знайдено.', statusCode: 404);
    }
    return testPngBytes;
  }

  @override
  Future<List<Classroom>> all() async => [
    for (final c in classroomsJson()) Classroom.fromJson(c),
  ];

  @override
  Future<Classroom> byId(String id) async => (await all()).firstWhere((c) => c.id == id);

  @override
  Future<Classroom?> mine() async =>
      hasMine ? Classroom.fromJson(classroomsJson().first) : null;
}

class FakeDisciplinesRepository extends DisciplinesRepository {
  FakeDisciplinesRepository() : super(Dio());

  @override
  Future<List<JournalOption>> options(String academicYear) async => [
    for (final o in journalOptionsJson) JournalOption.fromJson(o),
  ];

  @override
  Future<DisciplineSummary> summary({
    required String componentTermId,
    required String groupId,
    required String academicYear,
    required int semesterNumber,
  }) async => DisciplineSummary.fromJson(disciplineSummaryJson);
}

class FakeTeacherLoadRepository extends TeacherLoadRepository {
  FakeTeacherLoadRepository() : super(Dio());

  @override
  Future<TeacherLoad> mine(String academicYear) async =>
      TeacherLoad.fromJson(teacherLoadJson());
}

class FakeElectivesRepository extends ElectivesRepository {
  FakeElectivesRepository({this.selectError}) : super(Dio());

  Object? selectError;
  final calls = <String>[];
  late List<Map<String, dynamic>> _selections = electiveSelectionsJson();

  @override
  Future<List<ElectiveSeason>> blocks(String academicYear) async => [
    if (academicYear == '2026-2027')
      for (final s in electiveBlocksJson()) ElectiveSeason.fromJson(s),
  ];

  @override
  Future<List<ElectiveSelection>> selections(String academicYear) async => [
    if (academicYear == '2026-2027')
      for (final s in _selections) ElectiveSelection.fromJson(s),
  ];

  @override
  Future<void> select({required String seasonId, required String componentId}) async {
    calls.add('select:$seasonId:$componentId');
    if (selectError != null) throw selectError!;
    _selections = [
      ..._selections,
      {
        ...electiveSelectionsJson().first,
        'id': 'sel-new',
        'seasonId': seasonId,
        'componentId': componentId,
        'component': {'id': componentId, 'name': componentId},
      },
    ];
  }

  @override
  Future<void> cancel(String selectionId) async {
    calls.add('cancel:$selectionId');
    _selections = [for (final s in _selections) if (s['id'] != selectionId) s];
  }
}

class MemoryThemeStore extends ThemePreferenceStore {
  MemoryThemeStore();

  ThemeMode? saved;

  @override
  Future<ThemeMode?> read() async => saved;

  @override
  Future<void> write(ThemeMode mode) async => saved = mode;
}

/// Підміни всіх джерел даних — без мережі й платформних плагінів.
List<Override> fakeOverrides({
  AppUser? user = testStudent,
  FakeSession? session,
  Object? scheduleError,
  FakeJournalSessionRepository? journal,
  bool curator = true,
  FakeAdminRepository? admin,
  FakeNotificationsRepository? notifications,
  FakeSecurityRepository? security,
  FakeTimetableRepository? timetable,
  FakeSurveysRepository? surveys,
  FakeElectivesRepository? electives,
  FakeClassroomsRepository? classrooms,
}) => [
  electivesRepositoryProvider.overrideWithValue(
    electives ?? FakeElectivesRepository(),
  ),
  securityRepositoryProvider.overrideWithValue(
    security ?? FakeSecurityRepository(),
  ),
  timetableRepositoryProvider.overrideWithValue(
    timetable ?? FakeTimetableRepository(),
  ),
  groupsRepositoryProvider.overrideWithValue(FakeGroupsRepository()),
  studentsRepositoryProvider.overrideWithValue(FakeStudentsRepository()),
  classroomsRepositoryProvider.overrideWithValue(
    classrooms ?? FakeClassroomsRepository(),
  ),
  disciplinesRepositoryProvider.overrideWithValue(FakeDisciplinesRepository()),
  teacherLoadRepositoryProvider.overrideWithValue(FakeTeacherLoadRepository()),
  notificationsRepositoryProvider.overrideWithValue(
    notifications ?? FakeNotificationsRepository(),
  ),
  adminRepositoryProvider.overrideWithValue(admin ?? FakeAdminRepository()),
  sessionProvider.overrideWith(() => session ?? FakeSession(user)),
  clockProvider.overrideWithValue(() => fixedNow),
  profileRepositoryProvider.overrideWithValue(
    FakeProfileRepository(
      user?.role == UserRole.teacher ? teacherProfileJson : studentProfileJson,
    ),
  ),
  scheduleRepositoryProvider.overrideWithValue(
    FakeScheduleRepository(
      error: scheduleError,
      teacher: user?.role == UserRole.teacher,
    ),
  ),
  journalSessionRepositoryProvider.overrideWithValue(
    journal ?? FakeJournalSessionRepository(),
  ),
  groupRepositoryProvider.overrideWithValue(
    FakeGroupRepository(curator: curator),
  ),
  journalRepositoryProvider.overrideWithValue(FakeJournalRepository()),
  surveysRepositoryProvider.overrideWithValue(
    surveys ?? FakeSurveysRepository(),
  ),
  themePreferenceStoreProvider.overrideWithValue(MemoryThemeStore()),
];
