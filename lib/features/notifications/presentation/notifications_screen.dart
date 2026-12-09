import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/plural.dart';
import '../../../core/widgets/filter_chip.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/main_app_bar.dart';
import '../../../core/widgets/notification_item.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/application/session_controller.dart';
import '../../auth/domain/app_user.dart';
import '../application/notifications_providers.dart';
import '../data/notifications_repository.dart';
import '../domain/app_notification.dart';
import '../domain/notification_route.dart';

/// Фільтри центру сповіщень за роллю (як у макетах 06 і 07).
List<(String, NotificationCategory?)> notificationFilters(UserRole? role) =>
    switch (role) {
      UserRole.teacher => const [
        ('Усі', null),
        ('Розклад', NotificationCategory.schedule),
        ('Журнал', NotificationCategory.journal),
        ('Група', NotificationCategory.attendance),
      ],
      UserRole.student => const [
        ('Усі', null),
        ('Розклад', NotificationCategory.schedule),
        ('Оцінки', NotificationCategory.grades),
        ('Опитування', NotificationCategory.surveys),
      ],
      _ => const [('Усі', null), ('Безпека', NotificationCategory.security)],
    };

/// «Центр сповіщень»: фільтри, групи «Сьогодні / Вчора / Раніше», догрузка
/// курсором, натискання — прочитано й перехід за `data.route`.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  NotificationCategory? _category;

  NotificationFeedController get _ctrl =>
      ref.read(notificationFeedProvider(_category).notifier);

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _open(AppNotification n) async {
    final ok = await _ctrl.markRead(n.id);
    if (!mounted) return;
    if (!ok) _snack('Не вдалося позначити прочитаним.');
    final target = routeForNotification(n.data);
    if (target != null) context.push(target);
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(sessionProvider).value?.role;
    final feed = ref.watch(notificationFeedProvider(_category));
    final now = ref.watch(clockProvider)();
    final unread = feed.value?.unreadCount;

    return Scaffold(
      appBar: TopBar(
        title: 'Сповіщення',
        subtitle: unread == null
            ? null
            : unread == 0
            ? 'Усі прочитані'
            : '$unread ${plural(unread, 'непрочитане', 'непрочитані', 'непрочитаних')}',
        onBack: () => backOrHome(context),
        action: AppBarAction(
          icon: LucideIcons.settings,
          tooltip: 'Налаштування сповіщень',
          onPressed: () => context.push(Routes.notificationSettings),
        ),
      ),
      body: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.extentAfter < 400) _ctrl.loadMore();
          return false;
        },
        child: RefreshIndicator(
          onRefresh: () {
            ref.invalidate(unreadCountProvider);
            return ref.refresh(notificationFeedProvider(_category).future);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.screen,
                    AppSpace.s2,
                    AppSpace.screen,
                    AppSpace.s3,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            spacing: AppSpace.s2,
                            children: [
                              for (final (label, cat) in notificationFilters(
                                role,
                              ))
                                AppFilterChip(
                                  label: label,
                                  count: cat == null && (unread ?? 0) > 0
                                      ? unread
                                      : null,
                                  active: cat == _category,
                                  onTap: () => setState(() => _category = cat),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if ((unread ?? 0) > 0)
                SliverToBoxAdapter(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () async {
                        final ok = await _ctrl.markAllRead();
                        if (!ok && mounted) {
                          _snack('Не вдалося позначити всі прочитаними.');
                        }
                      },
                      icon: const Icon(LucideIcons.checkCheck, size: 18),
                      label: const Text('Прочитати всі'),
                    ),
                  ),
                ),
              ...feed.when(
                skipLoadingOnRefresh: true,
                loading: () => const [SliverToBoxAdapter(child: LoadingView())],
                error: (e, _) => [
                  SliverToBoxAdapter(
                    child: e is NotificationsUnavailableException
                        ? MessageView(
                            icon: LucideIcons.bellOff,
                            title: 'Сповіщення недоступні',
                            message: e.message,
                          )
                        : MessageView.error(
                            e,
                            onRetry: () => ref.invalidate(
                              notificationFeedProvider(_category),
                            ),
                          ),
                  ),
                ],
                data: (f) => f.items.isEmpty
                    ? const [
                        SliverToBoxAdapter(
                          child: MessageView(
                            icon: LucideIcons.bell,
                            title: 'Сповіщень немає',
                            message:
                                'Тут з\'являться зміни в розкладі, '
                                'нагадування та повідомлення безпеки.',
                          ),
                        ),
                      ]
                    : [
                        SliverList.builder(
                          itemCount: f.items.length,
                          itemBuilder: (context, i) {
                            final n = f.items[i];
                            final day = dayOf(n.createdAt, now);
                            final showHeader =
                                i == 0 ||
                                dayOf(f.items[i - 1].createdAt, now) != day;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (showHeader) _GroupHeader(day),
                                NotificationItem(
                                  tone: itemToneOf(n.tone),
                                  title: n.title,
                                  body: n.body,
                                  time: notificationTime(n.createdAt, now),
                                  unread: n.unread,
                                  onTap: () => _open(n),
                                ),
                              ],
                            );
                          },
                        ),
                        SliverToBoxAdapter(
                          child: f.loadingMore
                              ? const LoadingView(
                                  padding: EdgeInsets.all(AppSpace.s4),
                                )
                              : f.loadMoreError != null
                              ? Center(
                                  child: TextButton(
                                    onPressed: _ctrl.loadMore,
                                    child: const Text('Завантажити ще'),
                                  ),
                                )
                              : const SizedBox(height: AppSpace.s6),
                        ),
                      ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader(this.day);

  final NotificationDay day;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.s4,
        AppSpace.screen,
        AppSpace.s2,
      ),
      child: Text(switch (day) {
        NotificationDay.today => 'СЬОГОДНІ',
        NotificationDay.yesterday => 'ВЧОРА',
        NotificationDay.earlier => 'РАНІШЕ',
      }, style: AppText.overline.copyWith(color: c.mutedForeground)),
    );
  }
}

/// Час у стрічці: сьогодні/вчора — `9:05`, раніше — `5 груд.`
String notificationTime(DateTime createdAt, DateTime now) =>
    dayOf(createdAt, now) == NotificationDay.earlier
    ? DateFormat('d MMM', 'uk').format(createdAt)
    : DateFormat('H:mm', 'uk').format(createdAt);

NotificationItemTone itemToneOf(NotificationTone t) => switch (t) {
  NotificationTone.schedule => NotificationItemTone.schedule,
  NotificationTone.cancelled => NotificationItemTone.cancelled,
  NotificationTone.substitution => NotificationItemTone.substitution,
  NotificationTone.grade => NotificationItemTone.grade,
  NotificationTone.survey => NotificationItemTone.survey,
  NotificationTone.journal => NotificationItemTone.journal,
  NotificationTone.attendance => NotificationItemTone.attendance,
  NotificationTone.security => NotificationItemTone.security,
};
