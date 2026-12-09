import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_mykpefk/app/router.dart';
import 'package:mobile_mykpefk/app/routes.dart';
import 'package:mobile_mykpefk/core/api/api_exception.dart';
import 'package:mobile_mykpefk/core/widgets/app_select_field.dart';
import 'package:mobile_mykpefk/features/admin/domain/admin_models.dart';
import 'package:mobile_mykpefk/features/admin/domain/user_forms.dart';
import 'package:mobile_mykpefk/features/auth/domain/app_user.dart';

import '../../support/admin_fixtures.dart';
import '../../support/fakes.dart';
import '../../support/pump.dart';

void main() {
  setUpAll(() => initializeDateFormatting('uk'));

  final users = [for (final u in adminUsersJson()) AdminUser.fromJson(u)];
  AdminUser byId(String id) => users.firstWhere((u) => u.id == id);

  group('DTO', () {
    test('незв\'язані студенти й викладачі', () {
      final s = UnlinkedStudent.fromJson(unlinkedStudentsJson.first);
      expect(s.fullName, 'Бойко Дмитро Олегович');
      expect(s.details, 'КН-11 · 1 курс');
      expect(
        UnlinkedStudent.fromJson(unlinkedStudentsJson.last).details,
        isNull,
      );
      final t = UnlinkedTeacher.fromJson(unlinkedTeachersJson.first);
      expect(t.fullName, 'Гнатюк Ірина');
      expect(t.positionName, 'Викладач');
    });

    test('AdminUser: картка викладача й запис студента', () {
      expect(byId('u-melnyk').teacherId, 't-melnyk');
      expect(byId('u-melnyk').hasStudent, isFalse);
      expect(byId('u-koval').hasStudent, isTrue);
      expect(byId('u-koval').teacherId, isNull);
    });
  });

  group('створення (CreateUserDto)', () {
    test('email: формат і дублікат без урахування регістру', () {
      expect(validateUserEmail(''), 'Введіть email');
      expect(validateUserEmail('not-an-email'), 'Некоректний формат email');
      expect(
        validateUserEmail('A.Melnyk@kpefk.com.ua', existing: users),
        'Користувач з таким email вже існує',
      );
      expect(validateUserEmail(' new@kpefk.com.ua ', existing: users), isNull);
    });

    test('студент — обов\'язково запис ЄДЕБО; викладач — картка', () {
      const student = CreateUserDraft(email: 'new@kpefk.com.ua');
      expect(student.validate(), {'student': 'Оберіть студента'});
      final teacher = student.withRole(UserRole.teacher);
      expect(teacher.validate(), {'teacher': 'Оберіть викладача'});
      expect(
        student.withRole(UserRole.director).validate(),
        isEmpty, // картка для керівника — необов'язкова
      );
    });

    test('тіло запиту: лише доречні поля, зміна ролі скидає вибір', () {
      final draft = const CreateUserDraft(email: ' new@kpefk.com.ua ')
          .copyWith(studentId: 's-1');
      expect(draft.toJson(), {
        'email': 'new@kpefk.com.ua',
        'role': 'STUDENT',
        'studentId': 's-1',
      });
      final dir = draft.withRole(UserRole.director).copyWith(teacherId: 't-1');
      expect(dir.studentId, isNull);
      expect(dir.toJson(), {
        'email': 'new@kpefk.com.ua',
        'role': 'DIRECTOR',
        'teacherId': 't-1',
      });
      expect(
        dir.copyWith(clearTeacher: true).toJson().containsKey('teacherId'),
        isFalse,
      );
    });
  });

  group('редагування (UpdateUserByAdminDto, LinkTeacherDto)', () {
    test('план: лише змінені поля; картка — для дозволених ролей', () {
      final melnyk = byId('u-melnyk');
      final same = planUserUpdate(melnyk, EditUserDraft.of(melnyk));
      expect(same.isEmpty, isTrue);

      final plan = planUserUpdate(
        melnyk,
        EditUserDraft.of(melnyk).copyWith(
          email: 'andrii@kpefk.com.ua',
          role: UserRole.headOfDepartment,
          teacherId: 't-other',
        ),
      );
      expect(plan.patch, {
        'email': 'andrii@kpefk.com.ua',
        'role': 'HEAD_OF_DEPARTMENT',
      });
      expect((plan.teacher as LinkTeacher).teacherId, 't-other');

      final unlink = planUserUpdate(
        melnyk,
        EditUserDraft.of(melnyk).copyWith(clearTeacher: true),
      );
      expect(unlink.teacher, isA<UnlinkTeacher>());

      // Для диспетчера бекенд прив'язку не дозволяє — картку не чіпаємо.
      final dispatcher = planUserUpdate(
        melnyk,
        EditUserDraft.of(melnyk)
            .copyWith(role: UserRole.scheduleDispatcher, clearTeacher: true),
      );
      expect(dispatcher.teacher, isA<KeepTeacher>());
      expect(dispatcher.changesRole, isTrue);
    });

    test('email: власна адреса не вважається дублікатом', () {
      final koval = byId('u-koval');
      expect(EditUserDraft.of(koval).validate(koval, existing: users), isEmpty);
      expect(
        EditUserDraft.of(koval)
            .copyWith(email: 'head@kpefk.com.ua')
            .validate(koval, existing: users),
        {'email': 'Користувач з таким email вже існує'},
      );
    });

    test('наслідки зміни ролі — з коду бекенду', () {
      final head = byId('u-head');
      final fromHead = roleChangeConsequences(head, UserRole.teacher);
      expect(fromHead.first, contains('Права зміняться одразу'));
      expect(fromHead.join(), contains('Закріплені спеціальності (1)'));
      expect(fromHead.join(), contains('Без прив\'язаної картки викладача'));

      final student = roleChangeConsequences(byId('u-koval'), UserRole.teacher);
      expect(student.join(), contains('Запис студента лишиться'));

      final toDispatcher = roleChangeConsequences(
        byId('u-melnyk'),
        UserRole.scheduleDispatcher,
      );
      expect(toDispatcher.join(), contains('журнал заняття недоступний'));

      final toAdmin = roleChangeConsequences(
        byId('u-melnyk'),
        UserRole.administrator,
      );
      expect(toAdmin.join(), contains('повний доступ до адміністрування'));
      expect(
        roleChangeConsequences(byId('u-tkachuk'), UserRole.director).join(),
        contains('втратить доступ до адміністрування'),
      );
    });
  });

  group('екрани', () {
    Future<GoRouter> pump(
      WidgetTester tester,
      FakeAdminRepository repo,
      String initial,
    ) => pumpRoutes(
      tester,
      routes: [mainShellRoute()],
      initial: initial,
      overrides: fakeOverrides(user: testAdmin, admin: repo),
    );

    testWidgets('створення: перевірки, вибір студента, запит, картка', (
      tester,
    ) async {
      final repo = FakeAdminRepository();
      final router = await pump(tester, repo, Routes.users);
      await tester.tap(find.bySemanticsLabel('Створити користувача'));
      await tester.pumpAndSettle();
      expect(find.text('Новий користувач'), findsOneWidget);

      // Порожня форма — помилки, запиту немає.
      await tester.tap(find.text('Створити'));
      await tester.pumpAndSettle();
      expect(find.text('Введіть email'), findsOneWidget);
      expect(find.text('Оберіть студента'), findsOneWidget);
      expect(repo.created, isEmpty);

      // Дублікат email.
      await tester.enterText(find.byType(TextField), 'o.koval@kpefk.com.ua');
      await tester.tap(find.text('Створити'));
      await tester.pumpAndSettle();
      expect(find.text('Користувач з таким email вже існує'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'd.boiko@kpefk.com.ua');
      await tester.tap(find.text('Оберіть студента ЄДЕБО'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Бойко Дмитро Олегович'));
      await tester.pumpAndSettle();
      expect(find.text('Бойко Дмитро Олегович · КН-11'), findsOneWidget);

      await tester.tap(find.text('Створити'));
      await tester.pumpAndSettle();
      expect(repo.created.single, {
        'email': 'd.boiko@kpefk.com.ua',
        'role': 'STUDENT',
        'studentId': '5a1b2c3d-0000-4000-8000-000000000001',
      });
      expect(router.state.uri.path, Routes.user('u-new'));
      expect(
        find.textContaining('Тимчасовий пароль надіслано'),
        findsOneWidget,
      );
    });

    testWidgets('створення з картки студента: студент обраний наперед', (
      tester,
    ) async {
      final repo = FakeAdminRepository();
      await pump(
        tester,
        repo,
        Routes.newUserForStudent('5a1b2c3d-0000-4000-8000-000000000001'),
      );
      expect(find.text('Бойко Дмитро Олегович · КН-11'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'd.boiko@kpefk.com.ua');
      await tester.tap(find.text('Створити'));
      await tester.pumpAndSettle();
      expect(
        repo.created.single['studentId'],
        '5a1b2c3d-0000-4000-8000-000000000001',
      );
    });

    testWidgets('створення викладача з головної: роль наперед, помилка 409', (
      tester,
    ) async {
      final repo = FakeAdminRepository(
        actionError: const ApiException(
          'Цей викладач вже прив\'язаний до іншого акаунту.',
          statusCode: 409,
        ),
      );
      await pump(tester, repo, Routes.newUserWithRole(UserRole.teacher));
      expect(find.text('Викладач'), findsWidgets);
      await tester.enterText(find.byType(TextField), 'i.hnatiuk@kpefk.com.ua');
      await tester.tap(find.text('Створити'));
      await tester.pumpAndSettle();
      expect(find.text('Оберіть викладача'), findsOneWidget);

      await tester.tap(find.text('Оберіть викладача ЄДЕБО'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Гнатюк Ірина'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Створити'));
      await tester.pumpAndSettle();
      expect(
        find.text('Цей викладач вже прив\'язаний до іншого акаунту.'),
        findsOneWidget,
      );
      expect(find.text('Новий користувач'), findsOneWidget);
    });

    testWidgets('редагування: зміна ролі з наслідками → PATCH → картка', (
      tester,
    ) async {
      final repo = FakeAdminRepository();
      await pump(tester, repo, Routes.user('u-head'));
      await tester.scrollUntilVisible(find.text('Редагувати'), 200);
      await tester.tap(find.text('Редагувати'));
      await tester.pumpAndSettle();
      expect(find.text('Завідувач відділення'), findsWidgets);

      // Без змін — запиту немає.
      await tester.tap(find.text('Зберегти'));
      await tester.pumpAndSettle();
      expect(find.text('Змін немає'), findsOneWidget);
      expect(repo.patches, isEmpty);

      await tester.tap(find.text('Завідувач відділення').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Викладач').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Зберегти'));
      await tester.pumpAndSettle();
      expect(find.text('Зберегти зміни?'), findsOneWidget);
      expect(
        find.textContaining('Закріплені спеціальності (1)'),
        findsOneWidget,
      );
      expect(find.textContaining('Права зміняться одразу'), findsOneWidget);

      // Скасування — нічого не надсилається.
      await tester.tap(find.text('Скасувати'));
      await tester.pumpAndSettle();
      expect(repo.patches, isEmpty);

      await tester.tap(find.text('Зберегти'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Зберегти').last);
      await tester.pumpAndSettle();
      expect(repo.patches.single, {'role': 'TEACHER'});
      expect(find.text('Дані користувача оновлено'), findsOneWidget);
      // Повернулися на картку з новою роллю.
      expect(find.text('Користувач'), findsOneWidget);
      expect(find.text('Викладач'), findsWidgets);
    });

    testWidgets('редагування власного акаунта: роль змінити не можна', (
      tester,
    ) async {
      final repo = FakeAdminRepository();
      await pump(tester, repo, Routes.editUser('u-tkachuk'));
      expect(
        find.textContaining('Власну роль змінювати не можна'),
        findsOneWidget,
      );
      await tester.tap(find.text('Адміністратор'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing); // шторка не відкрилась
    });

    testWidgets('редагування: прив\'язка іншої картки викладача', (
      tester,
    ) async {
      final repo = FakeAdminRepository();
      await pump(tester, repo, Routes.editUser('u-melnyk'));
      // Підзаголовок панелі й поле «Картка викладача».
      expect(find.text('Мельник Андрій Сергійович'), findsNWidgets(2));
      await tester.tap(
        find.descendant(
          of: find.byType(AppSelectField),
          matching: find.text('Мельник Андрій Сергійович'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Гнатюк Ірина'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Зберегти'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('поточну картку буде звільнено'),
        findsOneWidget,
      );
      await tester.tap(find.text('Зберегти').last);
      await tester.pumpAndSettle();
      expect(repo.patches, isEmpty);
      expect(repo.teacherLinks, ['7e1b2c3d-0000-4000-8000-000000000001']);
    });
  });
}
