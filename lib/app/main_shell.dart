import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/widgets/app_tab_bar.dart';
import '../features/auth/application/session_controller.dart';
import '../features/auth/domain/app_user.dart';

/// Гілки `StatefulShellRoute` (порядок — як у `mainShellRoute()`).
abstract final class ShellBranch {
  static const home = 0;
  static const schedule = 1;
  static const grades = 2;
  static const journal = 3;
  static const group = 4;
  static const profile = 5;
  static const users = 6;
  static const adminStudents = 7;
}

/// Вкладка панелі → гілка маршрутизатора.
class ShellTab {
  const ShellTab(this.branch, this.item);

  final int branch;
  final AppTabItem item;
}

const _home = ShellTab(
  ShellBranch.home,
  AppTabItem(icon: LucideIcons.layoutDashboard, label: 'Головна'),
);
const _schedule = ShellTab(
  ShellBranch.schedule,
  AppTabItem(icon: LucideIcons.calendar, label: 'Розклад'),
);
const _profile = ShellTab(
  ShellBranch.profile,
  AppTabItem(icon: LucideIcons.user, label: 'Профіль'),
);

/// `TabBar` Role=Student (без «Завдання» — v1.2).
const studentTabs = [
  _home,
  _schedule,
  ShellTab(
    ShellBranch.grades,
    AppTabItem(icon: LucideIcons.chartColumn, label: 'Оцінки'),
  ),
  _profile,
];

/// `TabBar` Role=Teacher.
const teacherTabs = [
  _home,
  _schedule,
  ShellTab(
    ShellBranch.journal,
    AppTabItem(icon: LucideIcons.bookOpen, label: 'Журнал'),
  ),
  ShellTab(
    ShellBranch.group,
    AppTabItem(icon: LucideIcons.users, label: 'Групи'),
  ),
  _profile,
];

/// `TabBar` Role=Admin.
const adminTabs = [
  _home,
  ShellTab(
    ShellBranch.users,
    AppTabItem(icon: LucideIcons.userSearch, label: 'Користувачі'),
  ),
  _students,
  _schedule,
  _profile,
];

const _students = ShellTab(
  ShellBranch.adminStudents,
  AppTabItem(icon: LucideIcons.graduationCap, label: 'Студенти'),
);

/// Керівництво (завідувач, заступник, директор): розклад груп і викладачів,
/// довідник студентів; групи й відвідуваність — з головної.
const managementTabs = [_home, _schedule, _students, _profile];

/// Диспетчер розкладу: перегляд розкладу.
const dispatcherTabs = [_home, _schedule, _profile];

/// Невідома роль — головна й профіль.
const otherTabs = [_home, _profile];

List<ShellTab> tabsFor(UserRole? role) => switch (role) {
  UserRole.student => studentTabs,
  UserRole.teacher => teacherTabs,
  UserRole.administrator => adminTabs,
  UserRole.headOfDepartment ||
  UserRole.deputyDirector ||
  UserRole.director => managementTabs,
  UserRole.scheduleDispatcher => dispatcherTabs,
  _ => otherTabs,
};

/// Каркас головних екранів: вкладки зберігають свій стан і прокрутку
/// (`StatefulShellRoute.indexedStack`); набір вкладок — за роллю.
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(sessionProvider.select((s) => s.value?.role));
    final tabs = tabsFor(role);
    final current = tabs.indexWhere(
      (t) => t.branch == navigationShell.currentIndex,
    );
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: AppTabBar(
        items: [for (final t in tabs) t.item],
        currentIndex: current,
        onTap: (i) => navigationShell.goBranch(
          tabs[i].branch,
          // Повторне натискання активної вкладки — на її початковий екран.
          initialLocation: tabs[i].branch == navigationShell.currentIndex,
        ),
      ),
    );
  }
}
