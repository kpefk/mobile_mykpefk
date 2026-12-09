import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/application/session_controller.dart';
import '../features/auth/domain/app_user.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/password_recovery_screens.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/auth/presentation/two_factor_screen.dart';
import '../features/admin/domain/admin_models.dart';
import '../features/admin/presentation/user_card_screen.dart';
import '../features/admin/presentation/user_form_screens.dart';
import '../features/admin/presentation/users_screen.dart';
import '../features/attendance/presentation/attendance_screen.dart';
import '../features/dashboard/presentation/home_screen.dart';
import '../features/disciplines/presentation/discipline_summary_screen.dart';
import '../features/disciplines/presentation/disciplines_screen.dart';
import '../features/surveys/presentation/survey_screen.dart';
import '../features/surveys/presentation/surveys_screen.dart';
import '../features/teacher_load/presentation/teacher_load_screen.dart';
import '../features/classrooms/presentation/classroom_screen.dart';
import '../features/classrooms/presentation/classrooms_screen.dart';
import '../features/electives/presentation/electives_screen.dart';
import '../features/groups/domain/college_group.dart';
import '../features/groups/presentation/group_card_screen.dart';
import '../features/groups/presentation/groups_screen.dart';
import '../features/students/presentation/student_card_screen.dart';
import '../features/students/presentation/students_screen.dart';
import '../features/grades/presentation/grades_screen.dart';
import '../features/group/presentation/group_attendance_screen.dart';
import '../features/group/presentation/group_screen.dart';
import '../features/journal/application/journal_controller.dart';
import '../features/journal/presentation/journal_lesson_screen.dart';
import '../features/journal/presentation/journal_lessons_screen.dart';
import '../features/notifications/presentation/notification_settings_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/schedule/presentation/schedule_screen.dart';
import '../features/security/presentation/change_email_screen.dart';
import '../features/security/presentation/change_password_screen.dart';
import '../features/security/presentation/security_screen.dart';
import '../features/security/presentation/totp_setup_screen.dart';
import '../features/settings/presentation/coming_soon_screen.dart';
import '../features/more/presentation/more_screen.dart';
import 'main_shell.dart';
import 'navigation.dart';
import 'personal_access.dart';
import 'routes.dart';
import 'splash_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // GoRouter слухає Listenable, тож дзеркалимо стан сесії в ValueNotifier.
  final session = ValueNotifier<AsyncValue<AppUser?>>(const AsyncLoading());
  ref.listen(
    sessionProvider,
    (_, next) => session.value = next,
    fireImmediately: true,
  );

  // Особистий доступ (картка викладача, куратор, завідувач кабінету) теж
  // впливає на доступні маршрути.
  final access = ValueNotifier<PersonalAccess>(const PersonalAccess());
  ref.listen(
    personalAccessProvider,
    (_, next) => access.value = next,
    fireImmediately: true,
  );

  final router = GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: Listenable.merge([session, access]),
    redirect: (context, state) =>
        sessionRedirect(session.value, state.uri, access: access.value),
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: Routes.login,
        builder: (context, state) => const LoginScreen(),
        routes: [
          GoRoute(
            path: '2fa',
            builder: (context, state) => const TwoFactorScreen(),
          ),
        ],
      ),
      GoRoute(
        path: Routes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: Routes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
        routes: [
          GoRoute(
            path: 'sent',
            builder: (context, state) =>
                ResetLinkSentScreen(email: state.extra as String?),
          ),
        ],
      ),
      GoRoute(
        path: Routes.resetPassword,
        builder: (context, state) =>
            NewPasswordScreen(token: state.uri.queryParameters['token']),
        routes: [
          GoRoute(
            path: 'done',
            builder: (context, state) => const PasswordChangedScreen(),
          ),
        ],
      ),
      mainShellRoute(),
      GoRoute(
        path: Routes.attendance,
        builder: (context, state) => const AttendanceScreen(),
      ),
      GoRoute(
        path: Routes.notifications,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: Routes.notificationSettings,
        builder: (context, state) => const NotificationSettingsScreen(),
      ),
      securityRoute(),
      ...officeRoutes(),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    session.dispose();
    access.dispose();
  });
  return router;
});

/// «Безпека» та її підсторінки (усі ролі; `/settings/security` — також push).
GoRoute securityRoute() => GoRoute(
  path: Routes.securitySettings,
  builder: (context, state) => const SecurityScreen(),
  routes: [
    GoRoute(
      path: 'password',
      builder: (context, state) => const ChangePasswordScreen(),
    ),
    GoRoute(
      path: 'email',
      builder: (context, state) => const ChangeEmailScreen(),
    ),
    GoRoute(path: 'totp', builder: (context, state) => const TotpSetupScreen()),
  ],
);

/// Розділи поза вкладками (з «назад»): групи, кабінети, дисципліни з
/// журналом, навантаження викладача.
List<GoRoute> officeRoutes() => [
  GoRoute(
    path: Routes.groups,
    builder: (context, state) => GroupsScreen(
      initialFilter:
          state.uri.path == Routes.groups &&
              state.uri.queryParameters['filter'] != null
          ? GroupsFilter.fromName(state.uri.queryParameters['filter'])
          : null,
    ),
    routes: [
      GoRoute(
        path: ':id',
        builder: (context, state) =>
            GroupCardScreen(groupId: state.pathParameters['id']!),
      ),
    ],
  ),
  GoRoute(
    path: Routes.classrooms,
    builder: (context, state) => const ClassroomsScreen(),
    routes: [
      // `my` — перед `:id`, інакше збігся б як ідентифікатор.
      GoRoute(
        path: 'my',
        builder: (context, state) => const ClassroomScreen.mine(),
      ),
      GoRoute(
        path: ':id',
        builder: (context, state) =>
            ClassroomScreen(classroomId: state.pathParameters['id']!),
      ),
    ],
  ),
  GoRoute(
    path: Routes.disciplines,
    builder: (context, state) => const DisciplinesScreen(),
    routes: [
      GoRoute(
        path: 'summary',
        builder: (context, state) {
          final q = state.uri.queryParameters;
          final semester = int.tryParse(q['semester'] ?? '');
          final group = q['group'];
          final term = q['term'];
          final year = q['year'];
          if (semester == null ||
              group == null ||
              term == null ||
              year == null) {
            return const DisciplinesScreen();
          }
          return DisciplineSummaryScreen(
            summaryKey: (
              groupId: group,
              componentTermId: term,
              academicYear: year,
              semesterNumber: semester,
            ),
          );
        },
      ),
    ],
  ),
  GoRoute(
    path: Routes.teacherLoad,
    builder: (context, state) => const TeacherLoadScreen(),
  ),
  GoRoute(
    path: Routes.surveys,
    builder: (context, state) => const SurveysScreen(),
    routes: [
      GoRoute(
        path: ':id',
        builder: (context, state) =>
            SurveyScreen(surveyId: state.pathParameters['id']!),
      ),
    ],
  ),
  GoRoute(
    path: Routes.electives,
    builder: (context, state) => const ElectivesScreen(),
  ),
];

/// Вкладки головних екранів (нижня панель).
StatefulShellRoute mainShellRoute() => StatefulShellRoute.indexedStack(
  builder: (context, state, shell) => MainShell(navigationShell: shell),
  branches: [
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: Routes.home,
          builder: (context, state) => const HomeScreen(),
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: Routes.schedule,
          // `?date=YYYY-MM-DD&entry=<entryId>` — зі сповіщення про зміну.
          builder: (context, state) => ScheduleScreen(
            initialDate: _dateParam(state.uri.queryParameters['date']),
            focusEntryId: state.uri.queryParameters['entry'],
          ),
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: Routes.grades,
          builder: (context, state) => const GradesScreen(),
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: Routes.journal,
          // `state.uri` у вкладених маршрутах — повний шлях сторінки журналу,
          // тож дату з push беремо лише для самого `/journal`.
          builder: (context, state) => JournalLessonsScreen(
            initialDate: state.uri.path == Routes.journal
                ? _dateParam(state.uri.queryParameters['date'])
                : null,
          ),
          routes: [
            GoRoute(
              path: 'lesson',
              builder: (context, state) {
                final entry = state.uri.queryParameters['entry'];
                final date = _dateParam(state.uri.queryParameters['date']);
                if (entry == null || date == null) {
                  return const ComingSoonScreen(title: 'Журнал');
                }
                return JournalLessonScreen(journalKey: JournalKey(entry, date));
              },
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: Routes.group,
          builder: (context, state) => const GroupScreen(),
          routes: [
            GoRoute(
              path: 'attendance',
              builder: (context, state) => const GroupAttendanceScreen(),
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: Routes.profile,
          builder: (context, state) => const ProfileScreen(),
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: Routes.users,
          builder: (context, state) => UsersScreen(
            initialFilter:
                state.uri.path == Routes.users &&
                    state.uri.queryParameters['filter'] != null
                ? UsersFilter.fromName(state.uri.queryParameters['filter'])
                : null,
          ),
          routes: [
            // `new` — перед `:id`, інакше збігся б як ідентифікатор.
            GoRoute(
              path: 'new',
              builder: (context, state) {
                final role = UserRole.fromApi(
                  state.uri.queryParameters['role'],
                );
                return CreateUserScreen(
                  initialRole: role == UserRole.unknown ? null : role,
                  initialStudentId: state.uri.queryParameters['student'],
                );
              },
            ),
            GoRoute(
              path: ':id',
              builder: (context, state) =>
                  UserCardScreen(userId: state.pathParameters['id']!),
              routes: [
                GoRoute(
                  path: 'edit',
                  builder: (context, state) =>
                      EditUserScreen(userId: state.pathParameters['id']!),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: Routes.adminStudents,
          builder: (context, state) => const StudentsScreen(),
          routes: [
            GoRoute(
              path: ':id',
              builder: (context, state) =>
                  StudentCardScreen(studentId: state.pathParameters['id']!),
            ),
          ],
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: Routes.more,
          builder: (context, state) => const MoreScreen(),
        ),
      ],
    ),
  ],
);

/// `YYYY-MM-DD` із query (push `data.date`) або `null`.
DateTime? _dateParam(String? v) {
  if (v == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v)) return null;
  return DateTime.tryParse(v);
}

/// Перенаправлення за станом сесії:
/// - поки перевіряється збережена cookie — splash (запам'ятовуючи, куди
///   йшли, щоб deep link на кшталт `/reset-password?token=…` не загубився);
/// - без сесії — лише публічні екрани (вхід, реєстрація, відновлення);
/// - із сесією — публічні екрани недоступні, переводимо на головну;
/// - розділи, недоступні ролі чи особистому доступу (оцінки студента,
///   журнал без картки викладача, «Моя група» не куратора) — на головну.
@visibleForTesting
String? sessionRedirect(
  AsyncValue<AppUser?> session,
  Uri uri, {
  PersonalAccess access = const PersonalAccess(),
}) {
  final path = uri.path;

  if (!session.hasValue) {
    if (path == Routes.splash) return null;
    return Uri(
      path: Routes.splash,
      queryParameters: {'from': uri.toString()},
    ).toString();
  }

  final user = session.value;
  final from = path == Routes.splash ? uri.queryParameters['from'] : null;
  final fromPath = from == null ? null : Uri.tryParse(from)?.path;

  if (user == null) {
    if (fromPath != null && Routes.isPublic(fromPath)) return from;
    if (path == Routes.splash || !Routes.isPublic(path)) return Routes.login;
    return null;
  }

  if (fromPath != null &&
      !Routes.isPublic(fromPath) &&
      fromPath != Routes.splash) {
    return from;
  }
  if (path == Routes.splash || Routes.isPublic(path)) return Routes.home;
  // Розділи іншої ролі (напр. push «/journal» на телефоні студента).
  return Routes.allows(path, user.role, access) ? null : Routes.home;
}
