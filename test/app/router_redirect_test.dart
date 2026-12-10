import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mykpefk/app/navigation.dart';
import 'package:mobile_mykpefk/app/router.dart';
import 'package:mobile_mykpefk/app/routes.dart';
import 'package:mobile_mykpefk/features/auth/domain/app_user.dart';

void main() {
  const user = AppUser(id: '1', email: 'a@kpefk.com.ua', role: UserRole.student);
  const loading = AsyncLoading<AppUser?>();
  const guest = AsyncData<AppUser?>(null);
  const signedIn = AsyncData<AppUser?>(user);

  String? go(AsyncValue<AppUser?> s, String location) =>
      sessionRedirect(s, Uri.parse(location));

  group('поки сесія перевіряється', () {
    test('лишається на splash', () {
      expect(go(loading, Routes.splash), isNull);
    });

    test('deep link іде на splash і запам\'ятовується', () {
      final target = go(loading, '/reset-password?token=abc');
      final uri = Uri.parse(target!);
      expect(uri.path, Routes.splash);
      expect(uri.queryParameters['from'], '/reset-password?token=abc');
    });

    test('помилка без даних теж тримає на splash', () {
      expect(
        go(AsyncError<AppUser?>(Exception(), StackTrace.empty), Routes.splash),
        isNull,
      );
    });
  });

  group('без сесії', () {
    test('splash → вхід', () {
      expect(go(guest, Routes.splash), Routes.login);
    });

    test('закриті екрани → вхід', () {
      for (final path in [
        Routes.home,
        Routes.schedule,
        Routes.grades,
        Routes.profile,
        Routes.attendance,
        Routes.securitySettings,
      ]) {
        expect(go(guest, path), Routes.login, reason: path);
      }
    });

    test('публічні екрани доступні', () {
      for (final path in [
        Routes.login,
        Routes.twoFactor,
        Routes.register,
        Routes.forgotPassword,
        Routes.resetPassword,
      ]) {
        expect(go(guest, path), isNull, reason: path);
      }
    });

    test('відкладений deep link на скидання пароля відновлюється', () {
      final from = Uri.encodeQueryComponent('/reset-password?token=abc');
      expect(
        go(guest, '${Routes.splash}?from=$from'),
        '/reset-password?token=abc',
      );
    });
  });

  group('із сесією', () {
    test('splash і вхід → головна', () {
      expect(go(signedIn, Routes.splash), Routes.home);
      expect(go(signedIn, Routes.login), Routes.home);
      expect(go(signedIn, Routes.twoFactor), Routes.home);
    });

    test('головна доступна', () {
      expect(go(signedIn, Routes.home), isNull);
    });

    test('вкладки й маршрути push-сповіщень доступні', () {
      for (final path in [
        Routes.schedule,
        Routes.grades,
        Routes.profile,
        Routes.attendance,
        Routes.securitySettings,
      ]) {
        expect(go(signedIn, path), isNull, reason: path);
      }
    });

    test('push-маршрут під час перевірки сесії відновлюється', () {
      final target = Uri.parse(go(loading, '/schedule')!);
      expect(target.path, Routes.splash);
      expect(go(signedIn, target.toString()), '/schedule');
    });

    test('відкладений закритий маршрут відновлюється', () {
      expect(go(signedIn, '${Routes.splash}?from=%2Fhome'), Routes.home);
    });
  });

  group('ролі', () {
    const teacher = AsyncData<AppUser?>(
      AppUser(id: '2', email: 't@kpefk.com.ua', role: UserRole.teacher),
    );
    const admin = AsyncData<AppUser?>(
      AppUser(id: '3', email: 'adm@kpefk.com.ua', role: UserRole.administrator),
    );

    test('викладачеві доступні журнал і група (зокрема push-маршрути)', () {
      for (final path in [
        Routes.journal,
        '/journal?date=2026-12-08',
        Routes.journalLesson('e1', DateTime(2026, 12, 8)),
        Routes.group,
        Routes.groupAttendance,
        Routes.schedule,
        Routes.profile,
      ]) {
        expect(go(teacher, path), isNull, reason: path);
      }
    });

    test('розділи студента викладачеві недоступні', () {
      expect(go(teacher, Routes.grades), Routes.home);
      expect(go(teacher, Routes.attendance), Routes.home);
    });

    test('розділи викладача студентові й адміністратору недоступні', () {
      expect(go(signedIn, Routes.journal), Routes.home);
      expect(go(signedIn, Routes.groupAttendance), Routes.home);
      expect(go(admin, '/journal/lesson?entry=e&date=2026-12-08'), Routes.home);
    });

    test('push /group/attendance під час перевірки сесії відновлюється', () {
      final target = go(loading, Routes.groupAttendance)!;
      expect(go(teacher, target), Routes.groupAttendance);
    });

    test('шлях сторінки журналу', () {
      expect(
        Routes.journalLesson('e1', DateTime(2026, 1, 5)),
        '/journal/lesson?entry=e1&date=2026-01-05',
      );
    });
  });

  group('адміністратор', () {
    const admin = AsyncData<AppUser?>(
      AppUser(id: '3', email: 'adm@kpefk.com.ua', role: UserRole.administrator),
    );
    const director = AsyncData<AppUser?>(
      AppUser(id: '4', email: 'dir@kpefk.com.ua', role: UserRole.director),
    );
    const teacher = AsyncData<AppUser?>(
      AppUser(id: '2', email: 't@kpefk.com.ua', role: UserRole.teacher),
    );

    test('адміністратору доступні користувачі й картка', () {
      for (final path in [
        Routes.users,
        Routes.usersFiltered('inactive'),
        Routes.user('u-1'),
        Routes.newUser,
        Routes.newUserWithRole(UserRole.teacher),
        Routes.editUser('u-1'),
        Routes.adminStudents,
        Routes.home,
        Routes.profile,
      ]) {
        expect(go(admin, path), isNull, reason: path);
      }
    });

    test('не-адміністратори з /users* ідуть на головну', () {
      for (final s in [signedIn, teacher, director]) {
        expect(go(s, Routes.users), Routes.home);
        expect(go(s, Routes.user('u-1')), Routes.home);
        expect(go(s, Routes.newUser), Routes.home);
        expect(go(s, Routes.editUser('u-1')), Routes.home);
      }
    });

    test('довідник студентів — адміністратору й керівництву', () {
      expect(go(director, Routes.adminStudents), isNull);
      expect(go(director, Routes.student('s-1')), isNull);
      for (final s in [signedIn, teacher]) {
        expect(go(s, Routes.adminStudents), Routes.home);
        expect(go(s, Routes.student('s-1')), Routes.home);
      }
    });

    test('гість з /users — на вхід', () {
      expect(go(guest, Routes.users), Routes.login);
    });
  });

  group('керівництво, диспетчер і нові розділи', () {
    AsyncData<AppUser?> as(UserRole role) =>
        AsyncData(AppUser(id: role.name, email: 'x@kpefk.com.ua', role: role));
    final student = as(UserRole.student);
    final teacher = as(UserRole.teacher);
    final head = as(UserRole.headOfDepartment);
    final deputy = as(UserRole.deputyDirector);
    final dispatcher = as(UserRole.scheduleDispatcher);
    final admin = as(UserRole.administrator);

    test('безпека, розклад, сповіщення й «Ще» — усім ролям', () {
      for (final s in [student, teacher, head, dispatcher, admin]) {
        for (final path in [
          Routes.securitySettings,
          Routes.changePassword,
          Routes.changeEmail,
          Routes.totpSetup,
          Routes.schedule,
          Routes.notifications,
          Routes.more,
        ]) {
          expect(go(s, path), isNull, reason: '${s.value!.role} $path');
        }
      }
    });

    test('навчальні кабінети — CLASSROOM_ROLES (диспетчер і керівництво)', () {
      for (final s in [head, deputy, dispatcher, admin]) {
        expect(go(s, Routes.classrooms), isNull);
        expect(go(s, Routes.classroom('c-1')), isNull);
      }
      for (final s in [student, teacher]) {
        expect(go(s, Routes.classrooms), Routes.home);
        expect(go(s, Routes.classroom('c-1')), Routes.home);
      }
    });

    test('«Мій кабінет» — лише завідувачу кабінету (невідомо — пускаємо)', () {
      String? myRoom(AsyncData<AppUser?> s, PersonalAccess a) =>
          sessionRedirect(s, Uri.parse(Routes.myClassroom), access: a);
      expect(myRoom(teacher, const PersonalAccess()), isNull);
      expect(myRoom(teacher, const PersonalAccess(classroomHead: true)), isNull);
      expect(
        myRoom(teacher, const PersonalAccess(classroomHead: false)),
        Routes.home,
      );
      expect(
        myRoom(student, const PersonalAccess(classroomHead: true)),
        Routes.home,
      );
      expect(
        myRoom(dispatcher, const PersonalAccess(classroomHead: true)),
        Routes.home,
      );
    });

    test('групи — адміністрації й диспетчеру', () {
      for (final s in [head, deputy, dispatcher, admin]) {
        expect(go(s, Routes.groups), isNull);
        expect(go(s, Routes.groupsFiltered('noCurator')), isNull);
        expect(go(s, Routes.groupCard('g-1')), isNull);
      }
      for (final s in [student, teacher]) {
        expect(go(s, Routes.groups), Routes.home);
        expect(go(s, Routes.groupCard('g-1')), Routes.home);
      }
    });

    test('довідник студентів: завідувачу — так, диспетчеру — ні', () {
      expect(go(dispatcher, Routes.adminStudents), Routes.home);
      expect(go(head, Routes.adminStudents), isNull);
    });

    test('дисципліни з журналом — викладачу, керівництву, адміністратору', () {
      final summary = Routes.disciplineSummary(
        groupId: 'g',
        componentTermId: 't',
        academicYear: '2026-2027',
        semesterNumber: 3,
      );
      for (final s in [teacher, head, deputy, admin]) {
        expect(go(s, Routes.disciplines), isNull);
        expect(go(s, summary), isNull);
      }
      for (final s in [student, dispatcher]) {
        expect(go(s, Routes.disciplines), Routes.home);
        expect(go(s, summary), Routes.home);
      }
    });

    test('навантаження — викладачу та іншим ролям лише з карткою викладача', () {
      const withCard = PersonalAccess(hasTeacherProfile: true);
      String? load(AsyncData<AppUser?> s, PersonalAccess a) =>
          sessionRedirect(s, Uri.parse(Routes.teacherLoad), access: a);
      expect(load(teacher, const PersonalAccess()), isNull);
      expect(load(deputy, withCard), isNull);
      expect(load(admin, withCard), isNull);
      expect(load(deputy, const PersonalAccess()), Routes.home);
      expect(load(admin, const PersonalAccess()), Routes.home);
      // Бекенд 62ac19d відкрив `/teacher-load/my` завідувачу й диспетчеру.
      expect(load(head, withCard), isNull);
      expect(load(dispatcher, withCard), isNull);
      expect(load(head, const PersonalAccess()), Routes.home);
      expect(load(dispatcher, const PersonalAccess()), Routes.home);
      expect(load(student, withCard), Routes.home);
    });

    test('журнал заняття — керівництву й адміну лише з карткою викладача', () {
      const withCard = PersonalAccess(hasTeacherProfile: true);
      final lesson = Routes.journalLesson('e1', DateTime(2026, 12, 8));
      for (final s in [head, deputy, as(UserRole.director), admin]) {
        for (final path in [Routes.journal, '/journal?date=2026-12-08', lesson]) {
          expect(
            sessionRedirect(s, Uri.parse(path), access: withCard),
            isNull,
            reason: '${s.value!.role} $path',
          );
          expect(
            sessionRedirect(s, Uri.parse(path)),
            Routes.home,
            reason: '${s.value!.role} без картки $path',
          );
        }
      }
      expect(
        sessionRedirect(dispatcher, Uri.parse(Routes.journal), access: withCard),
        Routes.home,
      );
    });

    test('«Моя група» — куратору й завідувачу з групами', () {
      String? group(AsyncData<AppUser?> s, PersonalAccess a) =>
          sessionRedirect(s, Uri.parse(Routes.groupAttendance), access: a);
      const leader = PersonalAccess(groupLeader: true);
      const notLeader = PersonalAccess(groupLeader: false);
      expect(group(teacher, leader), isNull);
      expect(group(teacher, notLeader), Routes.home);
      expect(group(head, leader), isNull);
      expect(group(head, notLeader), Routes.home);
      expect(group(admin, leader), isNull);
      // Поки групи не завантажені — не блокуємо (push куратору).
      expect(group(head, const PersonalAccess()), isNull);
      expect(group(student, leader), Routes.home);
      expect(group(dispatcher, leader), Routes.home);
    });

    test('опитування й вибіркові — лише студенту (зокрема push /surveys)', () {
      for (final path in [Routes.surveys, Routes.survey('sv-1'), Routes.electives]) {
        expect(go(student, path), isNull, reason: path);
        for (final s in [teacher, head, admin]) {
          expect(go(s, path), Routes.home, reason: path);
        }
      }
      final target = go(const AsyncLoading<AppUser?>(), Routes.surveys)!;
      expect(go(student, target), Routes.surveys);
    });

    test('шлях зведення дисципліни', () {
      expect(
        Routes.disciplineSummary(
          groupId: 'g1',
          componentTermId: 't1',
          academicYear: '2026-2027',
          semesterNumber: 3,
        ),
        '/disciplines/summary?group=g1&term=t1&year=2026-2027&semester=3',
      );
    });
  });
}
