import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/widgets/app_tab_bar.dart';
import '../features/auth/application/session_controller.dart';
import '../features/auth/domain/app_user.dart';
import 'navigation.dart';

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
  static const more = 8;

  /// Гілка кореня вкладки [item] (`NavItem.isShellBranch`).
  static int? of(NavItem item) => switch (item) {
    NavItem.home => home,
    NavItem.schedule => schedule,
    NavItem.grades => grades,
    NavItem.journal => journal,
    NavItem.myGroup => group,
    NavItem.profile => profile,
    NavItem.users => users,
    NavItem.students => adminStudents,
    _ => null,
  };
}

/// Вкладка панелі → гілка маршрутизатора.
class ShellTab {
  const ShellTab(this.branch, this.item);

  final int branch;
  final AppTabItem item;
}

/// Підписи й іконки вкладок (Figma `TabBar`).
AppTabItem _tabItem(NavItem item) => switch (item) {
  NavItem.home => const AppTabItem(
    icon: LucideIcons.layoutDashboard,
    label: 'Головна',
  ),
  NavItem.schedule => const AppTabItem(
    icon: LucideIcons.calendar,
    label: 'Розклад',
  ),
  NavItem.grades => const AppTabItem(
    icon: LucideIcons.chartColumn,
    label: 'Оцінки',
  ),
  NavItem.journal => const AppTabItem(
    icon: LucideIcons.bookOpen,
    label: 'Журнал',
  ),
  NavItem.users => const AppTabItem(
    icon: LucideIcons.userSearch,
    label: 'Користувачі',
  ),
  NavItem.students => const AppTabItem(
    icon: LucideIcons.graduationCap,
    label: 'Студенти',
  ),
  NavItem.profile => const AppTabItem(icon: LucideIcons.user, label: 'Профіль'),
  _ => AppTabItem(icon: item.icon, label: item.compactLabel),
};

const _moreTab = ShellTab(
  ShellBranch.more,
  AppTabItem(icon: LucideIcons.ellipsis, label: 'Ще'),
);

/// Вкладки за роллю: перші — з макетів Figma (`tabItemsFor`), останньою —
/// «Ще» з рештою розділів ролі (не більше 5 вкладок).
List<ShellTab> tabsFor(UserRole? role) => [
  for (final item in tabItemsFor(role))
    ShellTab(ShellBranch.of(item)!, _tabItem(item)),
  if (hasMoreTab(role)) _moreTab,
];

/// Каркас головних екранів: вкладки зберігають свій стан і прокрутку
/// (`StatefulShellRoute.indexedStack`); набір вкладок — за роллю. Розділ-
/// гілка, відкритий із «Ще» (напр. журнал директора-викладача), підсвічує
/// вкладку «Ще».
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(sessionProvider.select((s) => s.value?.role));
    final tabs = tabsFor(role);
    var current = tabs.indexWhere(
      (t) => t.branch == navigationShell.currentIndex,
    );
    if (current < 0) {
      current = tabs.indexWhere((t) => t.branch == ShellBranch.more);
    }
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
