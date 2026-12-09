import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/list_item_nav.dart';
import '../../../core/widgets/main_app_bar.dart';
import '../../../core/widgets/progress_row.dart';
import '../../../core/widgets/quick_link.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/domain/app_user.dart';
import '../../groups/domain/college_group.dart';
import '../../settings/presentation/coming_soon_screen.dart';
import '../../notifications/application/notifications_providers.dart';
import '../application/admin_providers.dart';
import '../domain/admin_models.dart';

/// «Admin / Головна»: лічильники `GET /admin/dashboard-stats`.
class AdminHomeScreen extends ConsumerWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminStatsProvider);

    return Scaffold(
      appBar: MainAppBar(
        title: 'Головна',
        subtitle: 'Адміністратор системи',
        action: AppBarAction(
          icon: LucideIcons.bell,
          tooltip: 'Сповіщення',
          badge: ref.watch(unreadCountProvider).value,
          onPressed: () => context.push(Routes.notifications),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(adminStatsProvider.future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.s2,
            AppSpace.screen,
            AppSpace.s6,
          ),
          children: [
            ...stats.when(
              skipLoadingOnRefresh: true,
              loading: () => const [LoadingView()],
              error: (e, _) => [
                MessageView.error(
                  e,
                  onRetry: () => ref.invalidate(adminStatsProvider),
                ),
              ],
              data: (s) => _content(context, s),
            ),
            const SizedBox(height: AppSpace.s6),
            const SectionHeader(title: 'Швидкі переходи'),
            const SizedBox(height: AppSpace.s3),
            const _AdminQuickLinks(),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, AdminStats s) {
    void openUsers(UsersFilter f) => context.go(Routes.usersFiltered(f.name));
    final roleRows = <(String, int)>[
      ('Студенти', s.role(UserRole.student)),
      ('Викладачі', s.role(UserRole.teacher)),
      ('Завідувачі відділень', s.role(UserRole.headOfDepartment)),
      ('Диспетчери розкладу', s.role(UserRole.scheduleDispatcher)),
      (
        'Адміністрація',
        s.role(UserRole.deputyDirector) +
            s.role(UserRole.director) +
            s.role(UserRole.administrator),
      ),
    ];
    final maxRole = roleRows.fold(0, (m, r) => r.$2 > m ? r.$2 : m);

    return [
      StatCardRow(
        left: StatCard(
          label: 'Акаунтів у системі',
          value: formatCount(s.usersTotal),
          hint: '${formatCount(s.usersActive)} активних',
        ),
        right: StatCard(
          label: 'Студентів навчається',
          value: formatCount(s.studentsStudying),
          hint: '${formatCount(s.studentsTotal)} усього в ЄДЕБО',
        ),
      ),
      const SizedBox(height: AppSpace.s3),
      StatCardRow(
        left: StatCard(
          label: 'Викладачів працює',
          value: formatCount(s.teachersActive),
          hint: '${formatCount(s.teachersWithAccount)} мають акаунт',
        ),
        right: StatCard(
          label: 'Активних груп',
          value: formatCount(s.groupsActive),
          hint: '${formatCount(s.groupsArchived)} в архіві',
        ),
      ),
      const SizedBox(height: AppSpace.s6),
      const SectionHeader(
        title: 'Потребує уваги',
        description: 'Незавершені налаштування системи',
      ),
      const SizedBox(height: AppSpace.s3),
      AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s4,
          vertical: AppSpace.s1,
        ),
        child: Column(
          children: [
            NavListItem(
              icon: LucideIcons.triangleAlert,
              label: 'Групи без куратора',
              value: formatCount(s.groupsWithoutCurator),
              onTap: () => context.push(
                Routes.groupsFiltered(GroupsFilter.noCurator.name),
              ),
            ),
            NavListItem(
              icon: LucideIcons.triangleAlert,
              label: 'Викладачі без акаунту',
              value: formatCount(s.teachersWithoutAccount),
              onTap: () => showWebOnly(context, 'Створення акаунтів'),
            ),
            NavListItem(
              icon: LucideIcons.triangleAlert,
              label: 'Жодного разу не входили',
              value: formatCount(s.neverLoggedIn),
              onTap: () => openUsers(UsersFilter.neverLoggedIn),
            ),
            NavListItem(
              icon: LucideIcons.triangleAlert,
              label: 'Деактивовані акаунти',
              value: formatCount(s.usersInactive),
              onTap: () => openUsers(UsersFilter.inactive),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.s6),
      SectionHeader(
        title: 'Акаунти за ролями',
        description: 'Розподіл користувачів системи',
        link: 'Керувати',
        onLink: () => context.go(Routes.users),
      ),
      const SizedBox(height: AppSpace.s3),
      AppCard(
        child: Column(
          spacing: AppSpace.s4,
          children: [
            for (final (label, n) in roleRows)
              ProgressRow(
                label: label,
                percent: AdminStats.percent(n, maxRole),
                valueLabel: formatCount(n),
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.s6),
      const SectionHeader(
        title: 'Покриття акаунтами',
        description: 'Скільки осіб з ЄДЕБО мають доступ',
      ),
      const SizedBox(height: AppSpace.s3),
      AppCard(
        child: Column(
          spacing: AppSpace.s4,
          children: [
            ProgressRow(
              label: 'Студенти',
              percent: AdminStats.percent(
                s.studentsWithAccount,
                s.studentsStudying,
              ),
            ),
            ProgressRow(
              label: 'Викладачі',
              percent: AdminStats.percent(
                s.teachersWithAccount,
                s.teachersActive,
              ),
            ),
          ],
        ),
      ),
    ];
  }
}

class _AdminQuickLinks extends StatelessWidget {
  const _AdminQuickLinks();

  @override
  Widget build(BuildContext context) {
    QuickLink web(IconData icon, String label) => QuickLink(
      icon: icon,
      label: label,
      onTap: () => showWebOnly(context, label),
    );
    final links = [
      web(LucideIcons.userPlus, 'Вступна кампанія'),
      QuickLink(
        icon: LucideIcons.school,
        label: 'Кабінети',
        onTap: () => context.push(Routes.classrooms),
      ),
      web(LucideIcons.bookMarked, 'Освітні програми'),
      web(LucideIcons.building2, 'Про заклад'),
      web(LucideIcons.calendar, 'Конструктор розкладу'),
      QuickLink(
        icon: LucideIcons.users,
        label: 'Групи',
        onTap: () => context.push(Routes.groups),
      ),
    ];
    return Column(
      spacing: AppSpace.s3,
      children: [
        for (var i = 0; i < links.length; i += 2)
          Row(
            spacing: AppSpace.s3,
            children: [
              Expanded(child: links[i]),
              Expanded(child: links[i + 1]),
            ],
          ),
      ],
    );
  }
}
