import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/domain/app_user.dart';
import 'navigation.dart';

/// Шляхи маршрутів. Шляхи з push-сповіщень (`data.route`) — див. README,
/// розділ «Сповіщення».
abstract final class Routes {
  static const splash = '/splash';

  static const login = '/login';
  static const twoFactor = '/login/2fa';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const resetLinkSent = '/forgot-password/sent';

  /// Збігається з посиланням у листі бекенду: `{ALLOWED_ORIGIN}/reset-password?token=…`.
  static const resetPassword = '/reset-password';
  static const passwordChanged = '/reset-password/done';

  // Вкладки нижньої панелі (StatefulShellRoute).
  static const home = '/home';
  static const schedule = '/schedule';
  static const grades = '/grades';
  static const profile = '/profile';

  // Вкладки адміністратора.
  static const users = '/users';
  static const adminStudents = '/students';

  /// Список користувачів із фільтром: `/users?filter=inactive`.
  static String usersFiltered(String filter) =>
      Uri(path: users, queryParameters: {'filter': filter}).toString();

  static String user(String id) => '$users/$id';

  /// Створення користувача (адміністратор): `/users/new[?role=TEACHER]`.
  static const newUser = '/users/new';
  static String newUserWithRole(UserRole role) =>
      Uri(path: newUser, queryParameters: {'role': role.apiValue}).toString();

  /// Акаунт для студента з довідника: `/users/new?role=STUDENT&student=<id>`.
  static String newUserForStudent(String studentId) => Uri(
    path: newUser,
    queryParameters: {'role': UserRole.student.apiValue, 'student': studentId},
  ).toString();

  /// Редагування користувача: `/users/:id/edit`.
  static String editUser(String id) => '$users/$id/edit';

  // Вкладки викладача.
  static const journal = '/journal';
  static const group = '/group';

  /// Відвідуваність групи куратора (push «Ризик за відвідуваністю»).
  static const groupAttendance = '/group/attendance';

  /// Сторінка журналу заняття: `/journal/lesson?entry=<scheduleEntryId>&date=YYYY-MM-DD`.
  static String journalLesson(String scheduleEntryId, DateTime date) => Uri(
    path: '$journal/lesson',
    queryParameters: {
      'entry': scheduleEntryId,
      'date':
          '${date.year.toString().padLeft(4, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}',
    },
  ).toString();

  /// Меню «Ще» (вкладка всіх ролей).
  static const more = '/more';

  /// Чи доступний [path] ролі [role] з особистим доступом [access] — ті самі
  /// правила, що й видимість у меню (`navigation.dart`, дзеркало сайдбару
  /// вебу); невідомий особистий доступ не блокує. Інакше `sessionRedirect`
  /// веде на головну. Бекенд перевіряє права сам — це лише навігація.
  static bool allows(
    String path,
    UserRole role, [
    PersonalAccess access = const PersonalAccess(),
  ]) {
    // Відвідуваність студента (push «Ризик за відвідуваністю»).
    if (path == attendance) return role == UserRole.student;
    final item = navItemForPath(path);
    return item == null || canOpenNavItem(item, role, access);
  }

  // Поза вкладками (з кнопкою «назад»); `/attendance` і `/settings/security`
  // приходять у push-сповіщеннях.
  static const attendance = '/attendance';
  static const securitySettings = '/settings/security';

  /// Підсторінки «Безпеки» (усі ролі).
  static const changePassword = '/settings/security/password';
  static const changeEmail = '/settings/security/email';
  static const totpSetup = '/settings/security/totp';

  /// Групи (адміністрація й диспетчер): `/groups?filter=noCurator`,
  /// картка — `/groups/:id`.
  static const groups = '/groups';
  static String groupsFiltered(String filter) =>
      Uri(path: groups, queryParameters: {'filter': filter}).toString();
  static String groupCard(String id) => '$groups/$id';

  /// Картка студента в довіднику (вкладка «Студенти»).
  static String student(String id) => '$adminStudents/$id';

  /// Кабінети (усі ролі): список, `/classrooms/my` — кабінет, яким завідує
  /// викладач, `/classrooms/:id` — картка.
  static const classrooms = '/classrooms';
  static const myClassroom = '/classrooms/my';
  static String classroom(String id) => '$classrooms/$id';

  /// Опитування студента (push `SURVEY_NEW` → `/surveys`).
  static const surveys = '/surveys';
  static String survey(String id) => '$surveys/$id';

  /// Вибіркові дисципліни студента.
  static const electives = '/electives';

  /// Педагогічне навантаження викладача.
  static const teacherLoad = '/teacher-load';

  /// Дисципліни з журналом (успішність викладача, зведена відвідуваність
  /// керівництва) і зведена таблиця дисципліни групи.
  static const disciplines = '/disciplines';
  static String disciplineSummary({
    required String groupId,
    required String componentTermId,
    required String academicYear,
    required int semesterNumber,
  }) => Uri(
    path: '$disciplines/summary',
    queryParameters: {
      'group': groupId,
      'term': componentTermId,
      'year': academicYear,
      'semester': '$semesterNumber',
    },
  ).toString();

  /// Центр сповіщень і налаштування сповіщень (усі ролі).
  static const notifications = '/notifications';
  static const notificationSettings = '/settings/notifications';

  /// Маршрути, доступні без сесії. Авторизованого користувача з них
  /// переводимо на головну.
  static const _public = {
    login,
    twoFactor,
    register,
    forgotPassword,
    resetLinkSent,
    resetPassword,
    passwordChanged,
  };

  static bool isPublic(String path) => _public.contains(path);
}

/// «Назад» для екранів поза вкладками: якщо екран відкрито з push або
/// deep link і повертатися нікуди — на головну.
void backOrHome(BuildContext context) => backOrGo(context, Routes.home);

/// «Назад» або, якщо повертатися нікуди, перехід на [fallback].
void backOrGo(BuildContext context, String fallback) =>
    context.canPop() ? context.pop() : context.go(fallback);
