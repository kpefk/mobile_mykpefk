import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mykpefk/app/main_shell.dart';
import 'package:mobile_mykpefk/app/navigation.dart';
import 'package:mobile_mykpefk/features/auth/domain/app_user.dart';

/// Матриця видимості розділів — дзеркало `sidebar.tsx` вебу.
void main() {
  const none = PersonalAccess.none;
  const card = PersonalAccess(
    hasTeacherProfile: true,
    groupLeader: false,
    classroomHead: false,
  );
  const cardLeaderHead = PersonalAccess(
    hasTeacherProfile: true,
    groupLeader: true,
    classroomHead: true,
  );

  Set<NavItem> visible(UserRole role, PersonalAccess a) =>
      visibleNavItems(role, a).toSet();

  Set<NavItem> more(UserRole role, PersonalAccess a) =>
      moreMenuFor(role, a).values.expand((i) => i).toSet();

  test('студент: загальні розділи, без розділів викладача й управління', () {
    expect(visible(UserRole.student, none), {
      NavItem.home,
      NavItem.schedule,
      NavItem.grades,
      NavItem.electives,
      NavItem.assignments,
      NavItem.surveys,
      NavItem.notifications,
      NavItem.profile,
    });
    // Особистий доступ студентові нічого не додає.
    expect(
      visible(UserRole.student, cardLeaderHead),
      visible(UserRole.student, none),
    );
    expect(more(UserRole.student, none), {
      NavItem.electives,
      NavItem.assignments,
      NavItem.surveys,
      NavItem.notifications,
    });
  });

  test('викладач: журнал завжди; група й кабінет — за особистим доступом', () {
    const teacher = PersonalAccess(groupLeader: false, classroomHead: false);
    expect(visible(UserRole.teacher, teacher), {
      NavItem.home,
      NavItem.schedule,
      NavItem.assignments,
      NavItem.notifications,
      NavItem.journal,
      NavItem.groupJournal,
      NavItem.teacherLoad,
      NavItem.profile,
    });
    final full = visible(
      UserRole.teacher,
      const PersonalAccess(groupLeader: true, classroomHead: true),
    );
    expect(full, containsAll([NavItem.myGroup, NavItem.myClassroom]));
    expect(full, isNot(contains(NavItem.groups)));
    expect(full, isNot(contains(NavItem.classrooms)));
    // Журнал — вкладка, у «Ще» його немає.
    expect(
      more(UserRole.teacher, cardLeaderHead),
      isNot(contains(NavItem.journal)),
    );
  });

  test('директор без картки викладача: лише управління й журнал групи', () {
    final v = visible(UserRole.director, none);
    expect(
      v,
      containsAll([
        NavItem.groupJournal,
        NavItem.groups,
        NavItem.classrooms,
        NavItem.students,
        NavItem.schedule,
      ]),
    );
    expect(v, isNot(contains(NavItem.journal)));
    expect(v, isNot(contains(NavItem.teacherLoad)));
    expect(v, isNot(contains(NavItem.myGroup)));
    expect(v, isNot(contains(NavItem.myClassroom)));
    expect(
      v,
      isNot(contains(NavItem.users)),
    ); // `/admin/*` — лише адміністратор
    expect(v, isNot(contains(NavItem.grades)));
  });

  test('директор з карткою викладача: журнал заняття й навантаження', () {
    final v = visible(UserRole.director, card);
    expect(v, containsAll([NavItem.journal, NavItem.teacherLoad]));
    expect(v, isNot(contains(NavItem.myGroup)));
    final withAll = more(UserRole.director, cardLeaderHead);
    expect(
      withAll,
      containsAll([
        NavItem.journal,
        NavItem.teacherLoad,
        NavItem.myGroup,
        NavItem.myClassroom,
      ]),
    );
    // Студенти — вкладка, не дублюються в «Ще».
    expect(withAll, isNot(contains(NavItem.students)));
    final sections = moreMenuFor(UserRole.director, cardLeaderHead).keys;
    expect(sections, [
      NavSection.general,
      NavSection.teaching,
      NavSection.management,
    ]);
  });

  test(
    'завідувач: «Моя група» за закріпленими групами; навантаження з карткою',
    () {
      const headLeader = PersonalAccess(
        groupLeader: true,
        classroomHead: false,
      );
      final v = visible(UserRole.headOfDepartment, headLeader);
      expect(v, contains(NavItem.myGroup));
      expect(v, isNot(contains(NavItem.journal))); // без картки викладача
      expect(v, isNot(contains(NavItem.teacherLoad))); // без картки — порожньо
      expect(
        visible(UserRole.headOfDepartment, card),
        contains(NavItem.teacherLoad), // бекенд 62ac19d
      );
      expect(
        visible(UserRole.headOfDepartment, card),
        contains(NavItem.journal),
      );
      expect(
        visible(UserRole.headOfDepartment, const PersonalAccess()),
        isNot(contains(NavItem.myGroup)), // невідомо — у меню не показуємо
      );
    },
  );

  test(
    'диспетчер: розклад, групи, кабінети; навантаження з карткою; без журналів',
    () {
      final v = visible(UserRole.scheduleDispatcher, cardLeaderHead);
      expect(v, {
        NavItem.home,
        NavItem.schedule,
        NavItem.notifications,
        NavItem.groups,
        NavItem.classrooms,
        NavItem.teacherLoad,
        NavItem.profile,
      });
      expect(
        visible(UserRole.scheduleDispatcher, none),
        isNot(contains(NavItem.teacherLoad)),
      );
    },
  );

  test('адміністратор: користувачі; з карткою — розділи викладача', () {
    expect(visible(UserRole.administrator, none), contains(NavItem.users));
    expect(
      visible(UserRole.administrator, none),
      isNot(contains(NavItem.journal)),
    );
    expect(
      visible(UserRole.administrator, card),
      containsAll([NavItem.journal, NavItem.teacherLoad]),
    );
  });

  test('вкладки: не більше 5, «Ще» останньою, макетні — першими', () {
    for (final role in RoleSets.all) {
      final tabs = tabsFor(role);
      expect(tabs.length, lessThanOrEqualTo(5), reason: '$role');
      expect(tabs.last.item.label, 'Ще', reason: '$role');
      expect(tabs.first.item.label, 'Головна', reason: '$role');
    }
    expect(
      [for (final t in tabsFor(UserRole.student)) t.item.label],
      ['Головна', 'Розклад', 'Оцінки', 'Профіль', 'Ще'],
    );
    expect(
      [for (final t in tabsFor(UserRole.teacher)) t.item.label],
      ['Головна', 'Розклад', 'Журнал', 'Профіль', 'Ще'],
    );
    expect(
      [for (final t in tabsFor(UserRole.administrator)) t.item.label],
      ['Головна', 'Користувачі', 'Студенти', 'Профіль', 'Ще'],
    );
    expect(tabsFor(UserRole.unknown).map((t) => t.item.label), [
      'Головна',
      'Профіль',
    ]);
  });

  test('шляхи → розділи', () {
    expect(navItemForPath('/journal/lesson'), NavItem.journal);
    expect(navItemForPath('/group/attendance'), NavItem.myGroup);
    expect(navItemForPath('/groups/g-1'), NavItem.groups);
    expect(navItemForPath('/classrooms/my'), NavItem.myClassroom);
    expect(navItemForPath('/classrooms/c-1'), NavItem.classrooms);
    expect(navItemForPath('/users/new'), NavItem.users);
    expect(navItemForPath('/disciplines/summary'), NavItem.groupJournal);
    expect(navItemForPath('/schedule'), isNull);
    expect(navItemForPath('/more'), isNull);
  });
}
