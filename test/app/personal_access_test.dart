import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mykpefk/app/navigation.dart';
import 'package:mobile_mykpefk/app/personal_access.dart';
import 'package:mobile_mykpefk/features/auth/application/session_controller.dart';
import 'package:mobile_mykpefk/features/auth/domain/app_user.dart';
import 'package:mobile_mykpefk/features/classrooms/application/classrooms_providers.dart';
import 'package:mobile_mykpefk/features/group/application/group_providers.dart';
import 'package:mobile_mykpefk/features/profile/domain/profile.dart';

import '../support/fakes.dart';

void main() {
  test('AppUser і Profile: картка викладача з /auth/profile', () {
    final director = AppUser.fromJson({
      'id': 'u-dir',
      'email': 'dir@kpefk.com.ua',
      'role': 'DIRECTOR',
      'teacher': {
        'id': 't-1',
        'lastName': 'Петренко',
        'firstName': 'Ольга',
        'middleName': 'Іванівна',
        'positionName': 'Директор',
      },
    });
    expect(director.hasTeacherProfile, isTrue);
    expect(director.fullName, 'Петренко Ольга Іванівна');
    final plain = AppUser.fromJson({
      'id': 'u-2',
      'email': 'x@kpefk.com.ua',
      'role': 'DIRECTOR',
      'teacher': null,
    });
    expect(plain.hasTeacherProfile, isFalse);
    expect(
      Profile.fromJson({
        'id': 'u-dir',
        'email': 'dir@kpefk.com.ua',
        'role': 'DIRECTOR',
        'teacher': {'id': 't-1', 'lastName': 'Петренко'},
      }).hasTeacherProfile,
      isTrue,
    );
  });

  Future<PersonalAccess> accessOf(AppUser user, {bool curator = true}) async {
    final container = ProviderContainer(
      overrides: fakeOverrides(user: user, curator: curator),
    );
    addTearDown(container.dispose);
    final sub = container.listen(personalAccessProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(sessionProvider.future);
    // Запити особистого доступу.
    await container.read(myGroupsProvider.future);
    await container.read(myClassroomProvider.future);
    return container.read(personalAccessProvider);
  }

  test('директор без картки: групи й кабінет не запитуються', () async {
    final container = ProviderContainer(
      overrides: fakeOverrides(
        user: const AppUser(
          id: 'u-dir',
          email: 'dir@kpefk.com.ua',
          role: UserRole.director,
        ),
      ),
    );
    addTearDown(container.dispose);
    await container.read(sessionProvider.future);
    expect(container.read(personalAccessProvider), PersonalAccess.none);
  });

  test('директор з карткою, куратор і завідувач кабінету', () async {
    final a = await accessOf(
      const AppUser(
        id: 'u-dir',
        email: 'dir@kpefk.com.ua',
        role: UserRole.director,
        hasTeacherProfile: true,
      ),
    );
    expect(a.hasTeacherProfile, isTrue);
    expect(a.groupLeader, isTrue);
    expect(a.classroomHead, isTrue);
    expect(isNavItemVisible(NavItem.journal, UserRole.director, a), isTrue);
  });

  test('завідувач без картки: групи закріплених спеціальностей', () async {
    final leader = await accessOf(
      const AppUser(
        id: 'u-head',
        email: 'head@kpefk.com.ua',
        role: UserRole.headOfDepartment,
      ),
    );
    expect(leader.groupLeader, isTrue);
    expect(leader.classroomHead, isFalse); // без картки не запитується
    expect(
      isNavItemVisible(NavItem.myGroup, UserRole.headOfDepartment, leader),
      isTrue,
    );

    final noGroups = await accessOf(
      const AppUser(
        id: 'u-head',
        email: 'head@kpefk.com.ua',
        role: UserRole.headOfDepartment,
      ),
      curator: false,
    );
    expect(noGroups.groupLeader, isFalse);
    expect(
      isNavItemVisible(NavItem.myGroup, UserRole.headOfDepartment, noGroups),
      isFalse,
    );
  });
}
