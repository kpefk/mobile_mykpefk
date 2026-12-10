/// Видимість розділів за роллю й особистим доступом — дзеркало
/// `components/dashboard/sidebar.tsx` вебу (`NAV_ITEMS`, набори ролей,
/// `personalAccessRequirement`). Одна модель для меню «Ще», швидких
/// переходів головних екранів і перевірки маршрутів (`Routes.allows`).
library;

import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../features/auth/domain/app_user.dart';
import 'routes.dart';

/// Набори ролей вебу (`ATTENDANCE_ROLES`, `PRIVILEGED_ROLES` тощо).
abstract final class RoleSets {
  static const all = {
    UserRole.student,
    UserRole.teacher,
    UserRole.scheduleDispatcher,
    UserRole.headOfDepartment,
    UserRole.deputyDirector,
    UserRole.director,
    UserRole.administrator,
  };

  static const management = {
    UserRole.headOfDepartment,
    UserRole.deputyDirector,
    UserRole.director,
  };

  /// `PRIVILEGED_ROLES`: керівництво + адміністратор.
  static const privileged = {...management, UserRole.administrator};

  /// `ATTENDANCE_ROLES` (і бекенд `attendance.constants.ts`).
  static const attendance = {UserRole.teacher, ...privileged};

  /// `PERSONAL_TEACHER_ROLES`.
  static const personalTeacher = attendance;

  /// `STUDENT_AND_TEACHER_FEATURE_ROLES`.
  static const studentAndTeacher = {UserRole.student, ...attendance};

  /// `CLASSROOM_ROLES` і групи (`[...PRIVILEGED_ROLES, 'SCHEDULE_DISPATCHER']`).
  static const office = {UserRole.scheduleDispatcher, ...privileged};

  /// `GET /teacher-load/my` бекенду (з `62ac19d`): викладач, завідувач,
  /// диспетчер, заступник, директор, адміністратор — доступ визначає картка
  /// викладача, без неї відповідь порожня (тому в меню — лише з карткою).
  static const myTeacherLoad = {
    UserRole.teacher,
    UserRole.headOfDepartment,
    UserRole.scheduleDispatcher,
    UserRole.deputyDirector,
    UserRole.director,
    UserRole.administrator,
  };
}

/// `PersonalAccessRequirement` вебу.
enum PersonalRequirement {
  /// Роль TEACHER або прив'язана картка викладача.
  teacherProfile,

  /// `GET /group-leader/my-groups` не порожній (куратор або завідувач
  /// із закріпленими спеціальностями).
  groupLeader,

  /// `GET /classrooms/my` повертає кабінет.
  classroomHead,
}

/// Особистий доступ поточного користувача. `null` — ще не відомо
/// (запит триває або не вдався): у меню пункт не показується, а маршрут
/// не блокується (права все одно перевіряє бекенд).
@immutable
class PersonalAccess {
  const PersonalAccess({
    this.hasTeacherProfile = false,
    this.groupLeader,
    this.classroomHead,
  });

  static const none = PersonalAccess(groupLeader: false, classroomHead: false);

  final bool hasTeacherProfile;
  final bool? groupLeader;
  final bool? classroomHead;

  @override
  bool operator ==(Object other) =>
      other is PersonalAccess &&
      other.hasTeacherProfile == hasTeacherProfile &&
      other.groupLeader == groupLeader &&
      other.classroomHead == classroomHead;

  @override
  int get hashCode =>
      Object.hash(hasTeacherProfile, groupLeader, classroomHead);

  @override
  String toString() =>
      'PersonalAccess(teacher: $hasTeacherProfile, groupLeader: $groupLeader, '
      'classroomHead: $classroomHead)';
}

/// Розділи меню «Ще» (як групи сайдбару вебу).
enum NavSection {
  general('Загальне'),
  teaching('Для викладачів'),
  management('Управління');

  const NavSection(this.label);

  final String label;
}

/// Розділ застосунку, що є в сайдбарі вебу (плюс «Сповіщення» й «Профіль»).
enum NavItem {
  home(
    'Головна',
    LucideIcons.layoutDashboard,
    Routes.home,
    NavSection.general,
    RoleSets.all,
  ),
  schedule(
    'Розклад занять',
    LucideIcons.calendar,
    Routes.schedule,
    NavSection.general,
    RoleSets.all,
    shortLabel: 'Розклад',
  ),
  grades(
    'Успішність',
    LucideIcons.chartColumn,
    Routes.grades,
    NavSection.general,
    {UserRole.student},
  ),
  electives(
    'Вибіркові дисципліни',
    LucideIcons.bookMarked,
    Routes.electives,
    NavSection.general,
    {UserRole.student},
  ),

  /// Google Classroom: студентського маршруту бекенд не має — пояснення.
  assignments(
    'Завдання',
    LucideIcons.clipboardList,
    null,
    NavSection.general,
    RoleSets.studentAndTeacher,
  ),

  /// `GET /surveys/my` — лише STUDENT; керування опитуваннями — у вебі.
  surveys(
    'Опитування',
    LucideIcons.messageSquareText,
    Routes.surveys,
    NavSection.general,
    {UserRole.student},
  ),
  notifications(
    'Сповіщення',
    LucideIcons.bell,
    Routes.notifications,
    NavSection.general,
    RoleSets.all,
  ),

  /// Веб «Відвідуваність» (`/attendance`): відмітки й оцінки на занятті.
  journal(
    'Журнал заняття',
    LucideIcons.userCheck,
    Routes.journal,
    NavSection.teaching,
    RoleSets.attendance,
    requirement: PersonalRequirement.teacherProfile,
    shortLabel: 'Відвідуваність',
  ),

  /// Веб «Журнал групи» (`/journal`): зведення за дисциплінами груп.
  groupJournal(
    'Журнал групи',
    LucideIcons.bookOpenCheck,
    Routes.disciplines,
    NavSection.teaching,
    RoleSets.attendance,
  ),
  myGroup(
    'Моя група',
    LucideIcons.users,
    Routes.group,
    NavSection.teaching,
    RoleSets.personalTeacher,
    requirement: PersonalRequirement.groupLeader,
  ),
  myClassroom(
    'Мій кабінет',
    LucideIcons.doorOpen,
    Routes.myClassroom,
    NavSection.teaching,
    RoleSets.personalTeacher,
    requirement: PersonalRequirement.classroomHead,
  ),
  teacherLoad(
    'Педагогічне навантаження',
    LucideIcons.chartColumn,
    Routes.teacherLoad,
    NavSection.teaching,
    RoleSets.myTeacherLoad,
    requirement: PersonalRequirement.teacherProfile,
    shortLabel: 'Навантаження',
  ),
  groups(
    'Навчальні групи',
    LucideIcons.usersRound,
    Routes.groups,
    NavSection.management,
    RoleSets.office,
    shortLabel: 'Групи',
  ),
  classrooms(
    'Навчальні кабінети',
    LucideIcons.school,
    Routes.classrooms,
    NavSection.management,
    RoleSets.office,
    shortLabel: 'Кабінети',
  ),

  /// Веб показує всім `PRIVILEGED_ROLES`, але `/admin/*` бекенд відкриває
  /// лише ADMINISTRATOR — дзеркалимо бекенд.
  users(
    'Список користувачів',
    LucideIcons.userSearch,
    Routes.users,
    NavSection.management,
    {UserRole.administrator},
    shortLabel: 'Користувачі',
  ),
  students(
    'Список студентів',
    LucideIcons.graduationCap,
    Routes.adminStudents,
    NavSection.management,
    RoleSets.privileged,
    shortLabel: 'Студенти',
  ),
  profile(
    'Профіль',
    LucideIcons.user,
    Routes.profile,
    NavSection.general,
    RoleSets.all,
  );

  const NavItem(
    this.label,
    this.icon,
    this.route,
    this.section,
    this.roles, {
    this.requirement,
    this.shortLabel,
  });

  final String label;
  final IconData icon;

  /// `null` — розділу в застосунку немає (пояснення замість переходу).
  final String? route;
  final NavSection section;
  final Set<UserRole> roles;
  final PersonalRequirement? requirement;

  /// Підпис для швидких переходів і вкладок.
  final String? shortLabel;

  String get compactLabel => shortLabel ?? label;

  /// Пояснення для розділу без екрана в застосунку.
  String? get unavailableMessage => switch (this) {
    assignments =>
      'Завдання поки що переглядайте в Google Classroom — у застосунку '
          'їх буде додано пізніше.',
    _ => null,
  };

  /// Корінь вкладки (`StatefulShellRoute`): відкривається через `go`,
  /// решта — `push` з кнопкою «назад».
  bool get isShellBranch => switch (this) {
    home ||
    schedule ||
    grades ||
    journal ||
    myGroup ||
    users ||
    students => true,
    profile => true,
    _ => false,
  };
}

bool _meets(
  PersonalRequirement? r,
  UserRole role,
  PersonalAccess a, {
  required bool unknownAllowed,
}) => switch (r) {
  null => true,
  PersonalRequirement.teacherProfile =>
    role == UserRole.teacher || a.hasTeacherProfile,
  PersonalRequirement.groupLeader => a.groupLeader ?? unknownAllowed,
  PersonalRequirement.classroomHead => a.classroomHead ?? unknownAllowed,
};

/// Чи показувати [item] у меню (як `isVisible` сайдбару: поки особистий
/// доступ невідомий, пункт приховано).
bool isNavItemVisible(NavItem item, UserRole role, PersonalAccess access) =>
    item.roles.contains(role) &&
    _meets(item.requirement, role, access, unknownAllowed: false);

/// Чи пускати на маршрут [item] (невідомий особистий доступ не блокує —
/// напр. push «/group/attendance» до завантаження груп куратора).
bool canOpenNavItem(NavItem item, UserRole role, PersonalAccess access) =>
    item.roles.contains(role) &&
    _meets(item.requirement, role, access, unknownAllowed: true);

/// Розділи, видимі ролі (у порядку сайдбару).
List<NavItem> visibleNavItems(UserRole role, PersonalAccess access) => [
  for (final i in NavItem.values)
    if (isNavItemVisible(i, role, access)) i,
];

/// Вкладки нижньої панелі за роллю (без «Ще»; перші — з макетів Figma).
List<NavItem> tabItemsFor(UserRole? role) => switch (role) {
  UserRole.student => const [
    NavItem.home,
    NavItem.schedule,
    NavItem.grades,
    NavItem.profile,
  ],
  UserRole.teacher => const [
    NavItem.home,
    NavItem.schedule,
    NavItem.journal,
    NavItem.profile,
  ],
  UserRole.administrator => const [
    NavItem.home,
    NavItem.users,
    NavItem.students,
    NavItem.profile,
  ],
  UserRole.headOfDepartment || UserRole.deputyDirector || UserRole.director =>
    const [NavItem.home, NavItem.schedule, NavItem.students, NavItem.profile],
  UserRole.scheduleDispatcher => const [
    NavItem.home,
    NavItem.schedule,
    NavItem.profile,
  ],
  _ => const [NavItem.home, NavItem.profile],
};

/// Чи має роль вкладку «Ще».
bool hasMoreTab(UserRole? role) => role != null && role != UserRole.unknown;

/// Пункти меню «Ще»: видимі ролі розділи, яких немає серед вкладок,
/// згруповані як у сайдбарі вебу (порожні розділи пропущено).
Map<NavSection, List<NavItem>> moreMenuFor(
  UserRole role,
  PersonalAccess access,
) {
  final tabs = tabItemsFor(role).toSet();
  final result = <NavSection, List<NavItem>>{};
  for (final item in visibleNavItems(role, access)) {
    if (tabs.contains(item) ||
        item == NavItem.home ||
        item == NavItem.profile) {
      continue;
    }
    (result[item.section] ??= []).add(item);
  }
  return {
    for (final s in NavSection.values)
      if (result[s] != null) s: result[s]!,
  };
}

/// Розділ, якому належить [path] (для перевірки маршрутів); `null` —
/// маршрут без обмежень за роллю (`/schedule`, `/settings/*`, `/more` тощо).
NavItem? navItemForPath(String path) {
  bool under(String root) => path == root || path.startsWith('$root/');
  if (under(Routes.journal)) return NavItem.journal;
  if (under(Routes.group)) return NavItem.myGroup;
  if (path == Routes.teacherLoad) return NavItem.teacherLoad;
  if (under(Routes.disciplines)) return NavItem.groupJournal;
  if (under(Routes.users)) return NavItem.users;
  if (under(Routes.adminStudents)) return NavItem.students;
  if (under(Routes.groups)) return NavItem.groups;
  if (under(Routes.myClassroom)) return NavItem.myClassroom;
  if (under(Routes.classrooms)) return NavItem.classrooms;
  if (under(Routes.grades)) return NavItem.grades;
  if (under(Routes.surveys)) return NavItem.surveys;
  if (under(Routes.electives)) return NavItem.electives;
  return null;
}
