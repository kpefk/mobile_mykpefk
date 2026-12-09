import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/academic_calendar.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/utils/vocative.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/list_item_nav.dart';
import '../../../core/widgets/main_app_bar.dart';
import '../../../core/widgets/progress_row.dart';
import '../../../core/widgets/quick_link.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/application/session_controller.dart';
import '../../auth/domain/app_user.dart';
import '../../group/application/group_providers.dart';
import '../../groups/application/groups_providers.dart';
import '../../groups/domain/college_group.dart';
import '../../notifications/application/notifications_providers.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/presentation/profile_screen.dart' show roleBadgeOf;
import 'home_screen.dart' show HomeScreen;

/// Головна керівництва (завідувач, заступник, директор) і диспетчера
/// розкладу. Окремого макета немає: показники груп (`GET /groups`),
/// відвідуваність груп завідувача (`/group-leader/my-groups`) і переходи
/// до розкладу, груп, студентів, зведеної відвідуваності й кабінетів.
class OfficeHomeScreen extends ConsumerWidget {
  const OfficeHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final now = ref.watch(clockProvider)();
    final user = ref.watch(sessionProvider).value;
    final role = user?.role ?? UserRole.unknown;
    final management = role.isManagement;
    final profile = ref.watch(profileProvider).value;
    final firstName = profile?.firstName ?? HomeScreen.firstNameOf(user?.fullName);
    final groups = ref.watch(allGroupsProvider);

    Future<void> refresh() async {
      ref.invalidate(unreadCountProvider);
      final futures = <Future<Object?>>[
        ref.refresh(allGroupsProvider.future),
        ref.refresh(profileProvider.future),
        if (management) ref.refresh(myGroupsProvider.future),
      ];
      await Future.wait(futures.map((f) => f.catchError((_) => null)));
    }

    final year = AcademicCalendar.displayYear(
      AcademicCalendar.academicYearOf(now),
    );
    return Scaffold(
      appBar: MainAppBar(
        title: firstName == null
            ? 'Вітаємо!'
            : 'Вітаємо, ${vocativeName(firstName)}!',
        subtitle: AppDateFormat.weekdayDayMonth(now),
        action: AppBarAction(
          icon: LucideIcons.bell,
          tooltip: 'Сповіщення',
          badge: ref.watch(unreadCountProvider).value,
          onPressed: () => context.push(Routes.notifications),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.s2,
            AppSpace.screen,
            AppSpace.s6,
          ),
          children: [
            Text(
              '${roleBadgeOf(role).$1} · $year н. р., '
              '${AcademicCalendar.termOf(now)} семестр',
              style: AppText.body.copyWith(color: c.mutedForeground),
            ),
            const SizedBox(height: AppSpace.s6),
            groups.when(
              skipLoadingOnRefresh: true,
              loading: () => const LoadingView(),
              error: (e, _) => MessageView.error(
                e,
                onRetry: () => ref.invalidate(allGroupsProvider),
              ),
              data: (all) => _GroupStats(groups: all),
            ),
            if (management) ...[
              const SizedBox(height: AppSpace.s6),
              const _AttendanceSection(),
            ],
            const SizedBox(height: AppSpace.s6),
            const SectionHeader(title: 'Швидкі переходи'),
            const SizedBox(height: AppSpace.s3),
            _OfficeQuickLinks(management: management),
          ],
        ),
      ),
    );
  }
}

class _GroupStats extends StatelessWidget {
  const _GroupStats({required this.groups});

  final List<CollegeGroup> groups;

  @override
  Widget build(BuildContext context) {
    final active = groups.where(GroupsFilter.active.matches).toList();
    final students = active.fold(0, (n, g) => n + g.studentsCount);
    final noCurator = groups.where(GroupsFilter.noCurator.matches).length;
    return StatCardRow(
      left: StatCard(
        label: 'Активних груп',
        value: formatCount(active.length),
        hint: noCurator == 0
            ? 'усі з кураторами'
            : '${formatCount(noCurator)} без куратора',
        tone: noCurator == 0 ? StatCardTone.normal : StatCardTone.warning,
      ),
      right: StatCard(
        label: 'Студентів у групах',
        value: formatCount(students),
        hint: 'за даними ЄДЕБО',
      ),
    );
  }
}

/// Відвідуваність груп: у завідувача — групи закріплених спеціальностей
/// (найнижча відвідуваність першою); заступнику й директору бекенд не
/// повертає зведення по всіх групах одним запитом — переходи до груп і
/// дисциплін.
class _AttendanceSection extends ConsumerWidget {
  const _AttendanceSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(myGroupsProvider);
    final rated = [
      for (final g in mine.value ?? const [])
        if (g.attendance?.percent != null) g,
    ]..sort((a, b) => a.attendance!.rate!.compareTo(b.attendance!.rate!));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        SectionHeader(
          title: 'Відвідуваність',
          description: rated.isEmpty
              ? 'Зведення за групами й дисциплінами'
              : 'Групи ваших спеціальностей',
          link: rated.isEmpty ? null : 'Усі групи',
          onLink: () => context.push(Routes.groups),
        ),
        if (rated.isNotEmpty)
          AppCard(
            child: Column(
              spacing: AppSpace.s4,
              children: [
                for (final g in rated.take(5))
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => context.push(Routes.groupCard(g.id)),
                    child: ProgressRow(
                      label: g.name,
                      percent: g.attendance!.percent!,
                      warning: g.attendance!.atRisk,
                    ),
                  ),
              ],
            ),
          ),
        AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s4,
            vertical: AppSpace.s1,
          ),
          child: Column(
            children: [
              NavListItem(
                icon: LucideIcons.users,
                label: 'За групами',
                onTap: () => context.push(Routes.groups),
              ),
              NavListItem(
                icon: LucideIcons.bookOpen,
                label: 'За дисциплінами',
                onTap: () => context.push(Routes.disciplines),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OfficeQuickLinks extends StatelessWidget {
  const _OfficeQuickLinks({required this.management});

  final bool management;

  @override
  Widget build(BuildContext context) {
    final links = [
      QuickLink(
        icon: LucideIcons.calendar,
        label: 'Розклад',
        onTap: () => context.go(Routes.schedule),
      ),
      QuickLink(
        icon: LucideIcons.users,
        label: 'Групи',
        onTap: () => context.push(Routes.groups),
      ),
      if (management) ...[
        QuickLink(
          icon: LucideIcons.graduationCap,
          label: 'Студенти',
          onTap: () => context.go(Routes.adminStudents),
        ),
        QuickLink(
          icon: LucideIcons.userCheck,
          label: 'Відвідуваність',
          onTap: () => context.push(Routes.disciplines),
        ),
      ],
      QuickLink(
        icon: LucideIcons.school,
        label: 'Кабінети',
        onTap: () => context.push(Routes.classrooms),
      ),
      QuickLink(
        icon: LucideIcons.user,
        label: 'Профіль',
        onTap: () => context.go(Routes.profile),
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
