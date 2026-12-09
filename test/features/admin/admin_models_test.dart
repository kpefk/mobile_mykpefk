import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mykpefk/core/api/api_exception.dart';
import 'package:mobile_mykpefk/features/admin/application/admin_providers.dart';
import 'package:mobile_mykpefk/features/admin/domain/admin_models.dart';
import 'package:mobile_mykpefk/features/admin/presentation/user_card_screen.dart';
import 'package:mobile_mykpefk/features/admin/presentation/users_screen.dart';
import 'package:mobile_mykpefk/features/auth/domain/app_user.dart';

import '../../support/admin_fixtures.dart';
import '../../support/fakes.dart';

void main() {
  final users = [for (final u in adminUsersJson()) AdminUser.fromJson(u)];

  test('розбирає AdminDashboardStatsDto', () {
    final s = AdminStats.fromJson(adminStatsJson);
    expect(s.usersTotal, 1284);
    expect(s.usersInactive, 94);
    expect(s.neverLoggedIn, 56);
    expect(s.role(UserRole.student), 1046);
    expect(s.staffAccounts, 14);
    expect(s.teachersWithoutAccount, 13);
    expect(s.groupsWithoutCurator, 3);
    expect(AdminStats.percent(983, 1046), 94);
    expect(AdminStats.percent(5, 0), 0);
  });

  test('розбирає UserEntity адмінки', () {
    final teacher = users[0];
    expect(teacher.displayName, 'Мельник Андрій Сергійович');
    expect(teacher.positionName, 'Викладач');
    expect(teacher.twoFactorLabel, 'Увімкнено (застосунок)');
    expect(teacher.createdAt, DateTime.utc(2025, 9, 1, 8).toLocal());

    final student = users[1];
    expect(student.displayName, 'Коваль Олена Вікторівна');
    expect(student.groupName, 'КН-21');
    expect(student.twoFactorOn, isFalse);

    // Без профілю — email замість імені.
    expect(users[2].displayName, 'v.tkachuk@kpefk.com.ua');
    expect(users[4].specialties, ['121 Інженерія програмного забезпечення']);
    expect(users[4].isFirstLogin, isTrue);
  });

  test('фільтри, лічильники й пошук', () {
    final counts = countByFilter(users);
    expect(counts[UsersFilter.all], 5);
    expect(counts[UsersFilter.students], 2);
    expect(counts[UsersFilter.teachers], 1);
    expect(counts[UsersFilter.staff], 2);
    expect(counts[UsersFilter.inactive], 1);
    expect(counts[UsersFilter.neverLoggedIn], 1);

    expect(
      filterUsers(users, query: 'коваль').single.id,
      'u-koval',
    );
    expect(
      filterUsers(users, query: 'MELNYK@').single.id,
      'u-melnyk',
    );
    expect(
      filterUsers(users, filter: UsersFilter.students, query: 'мельник'),
      isEmpty,
    );
    expect(UsersFilter.fromName('inactive'), UsersFilter.inactive);
    expect(UsersFilter.fromName('щось'), UsersFilter.all);
  });

  test('мета рядка деактивованого — дата останньої зміни', () {
    expect(userRowMeta(users[1]), 'o.koval@kpefk.com.ua');
    expect(userRowMeta(users[3]), startsWith('Деактивований · '));
    expect(userRowMeta(users[3]), endsWith('.11.2026'));
  });

  test('тексти підтвердження називають користувача й наслідки', () {
    final reset = confirmTextOf(AdminAction.resetPassword, users[1]);
    expect(reset.body, contains('Коваль Олена Вікторівна'));
    expect(reset.body, contains('o.koval@kpefk.com.ua'));
    expect(reset.body, contains('тимчасовий пароль'));
    final off = confirmTextOf(AdminAction.deactivate, users[1]);
    expect(off.body, contains('сесії'));
  });

  group('дії: репозиторій і оновлення картки', () {
    Future<(ProviderContainer, FakeAdminRepository)> setUpContainer({
      Object? error,
    }) async {
      final repo = FakeAdminRepository(actionError: error);
      final c = ProviderContainer(
        overrides: fakeOverrides(user: testAdmin, admin: repo),
      );
      addTearDown(c.dispose);
      c.listen(adminUserProvider('u-koval'), (_, _) {});
      await c.read(adminUserProvider('u-koval').future);
      return (c, repo);
    }

    test('деактивація викликає DELETE і перечитує картку', () async {
      final (c, repo) = await setUpContainer();
      expect(repo.userLoads, 1);
      await c.read(adminActionsProvider).run(AdminAction.deactivate, 'u-koval');
      expect(repo.calls, ['deactivate:u-koval']);
      final fresh = await c.read(adminUserProvider('u-koval').future);
      expect(repo.userLoads, 2);
      expect(fresh.isActive, isFalse);

      await c.read(adminActionsProvider).run(AdminAction.activate, 'u-koval');
      expect((await c.read(adminUserProvider('u-koval').future)).isActive, isTrue);
    });

    test('помилка дії прокидається, картка не змінюється', () async {
      final (c, repo) = await setUpContainer(
        error: const ApiException('Недостатньо прав.', statusCode: 403),
      );
      await expectLater(
        c.read(adminActionsProvider).run(AdminAction.resetPassword, 'u-koval'),
        throwsA(isA<ApiException>()),
      );
      expect(repo.calls, ['resetPassword:u-koval']);
      expect(repo.userLoads, 1);
    });
  });
}
