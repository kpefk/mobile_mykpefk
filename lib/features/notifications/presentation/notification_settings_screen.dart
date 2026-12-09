import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/list_item_nav.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/setting_row.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/application/session_controller.dart';
import '../../auth/domain/app_user.dart';
import '../../group/application/group_providers.dart';
import '../../group/domain/group.dart';
import '../application/notifications_providers.dart';
import '../data/notifications_repository.dart';
import '../domain/app_notification.dart';

/// «Налаштування сповіщень» (06 / 07): що надсилати, тихі години.
/// Перемикачі зберігаються одразу (`PATCH /notifications/preferences`),
/// при помилці повертаються назад. Безпека не вимикається.
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(notificationPreferencesProvider);
    final role = ref.watch(sessionProvider).value?.role;

    return Scaffold(
      appBar: TopBar(
        title: 'Сповіщення',
        subtitle: 'Профіль',
        onBack: () => backOrGo(context, Routes.profile),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(notificationPreferencesProvider.future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.s2,
            AppSpace.screen,
            AppSpace.s6,
          ),
          children: prefs.when(
            skipLoadingOnRefresh: true,
            loading: () => const [LoadingView()],
            error: (e, _) => [
              e is NotificationsUnavailableException
                  ? MessageView(
                      icon: LucideIcons.bellOff,
                      title: 'Налаштування недоступні',
                      message: e.message,
                    )
                  : MessageView.error(
                      e,
                      onRetry: () =>
                          ref.invalidate(notificationPreferencesProvider),
                    ),
            ],
            data: (p) => _content(context, ref, p, role),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    WidgetRef ref,
    NotificationPreferences p,
    UserRole? role,
  ) {
    final c = context.colors;
    final ctrl = ref.read(notificationPreferencesProvider.notifier);

    Future<void> set(String key, Object value) async {
      try {
        await ctrl.set(key, value);
      } on Object catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('Не збережено: ${errorMessageOf(e)}')),
          );
      }
    }

    Widget row(
      String key,
      bool value,
      String label,
      String description, {
      bool divider = true,
    }) => SettingRow(
      label: label,
      description: description,
      value: value,
      divider: divider,
      onChanged: (v) => set(key, v),
    );

    const security = SettingRow(
      label: 'Безпека акаунта',
      description:
          'Вхід з нового пристрою, зміна пароля чи 2FA. '
          'Вимкнути не можна',
      value: true,
      locked: true,
      divider: false,
    );

    Future<void> pickTime(String key, String current) async {
      final parts = current.split(':');
      final picked = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(
          hour: int.tryParse(parts.first) ?? 0,
          minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
        ),
      );
      if (picked == null) return;
      await set(key, formatClock(picked));
    }

    Future<void> pickQuiet() async {
      await pickTime('quietFrom', p.quietFrom);
      if (!context.mounted) return;
      await pickTime('quietTo', p.quietTo);
    }

    Widget card(List<Widget> children) => AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s4,
        vertical: AppSpace.s1,
      ),
      child: Column(children: children),
    );

    final curated = role == UserRole.teacher
        ? ref
              .watch(myGroupsProvider)
              .value
              ?.where((g) => g.access == GroupAccess.curator)
              .firstOrNull
        : null;

    final categories = switch (role) {
      UserRole.student => [
        const SectionHeader(title: 'Що надсилати'),
        const SizedBox(height: AppSpace.s3),
        card([
          row(
            'schedule',
            p.schedule,
            'Зміни в розкладі',
            'Заміни, перенесення та скасування пар на найближчі 14 днів',
          ),
          row(
            'grades',
            p.grades,
            'Оцінки',
            'Нові поточні та семестрові оцінки',
          ),
          row(
            'showGradeValue',
            p.showGradeValue,
            'Показувати оцінку в сповіщенні',
            'Значення буде видно на заблокованому екрані',
          ),
          row(
            'attendance',
            p.attendance,
            'Відвідуваність',
            'Попередження, якщо відвідуваність нижче 75%',
          ),
          row(
            'surveys',
            p.surveys,
            'Опитування',
            'Нові опитування та нагадування про дедлайн',
          ),
          row(
            'electives',
            p.electives,
            'Вибіркові дисципліни',
            'Відкриття вибору та останній день',
          ),
          security,
        ]),
      ],
      UserRole.teacher => [
        const SectionHeader(title: 'Мої заняття'),
        const SizedBox(height: AppSpace.s3),
        card([
          row(
            'schedule',
            p.schedule,
            'Зміни в моєму розкладі',
            'Скасування, перенесення, інша аудиторія та призначення '
                'на заміну',
          ),
          row(
            'journalReminder',
            p.journalReminder,
            'Нагадування про журнал',
            'О ${p.journalReminderTime}, якщо є заняття без відмітки '
                'присутності',
          ),
          NavListItem(
            icon: LucideIcons.clock,
            label: 'Час нагадування',
            value: p.journalReminderTime,
            onTap: () => pickTime('journalReminderTime', p.journalReminderTime),
          ),
        ]),
        if (curated != null) ...[
          const SizedBox(height: AppSpace.s6),
          SectionHeader(
            title: 'Кураторство',
            description: 'Група ${curated.name}',
          ),
          const SizedBox(height: AppSpace.s3),
          card([
            row(
              'curatorAttendance',
              p.curatorAttendance,
              'Ризик за відвідуваністю',
              'Якщо у студента групи відвідуваність нижче 75%',
            ),
            row(
              'curatorGroupSchedule',
              p.curatorGroupSchedule,
              'Зміни в розкладі групи',
              'Усі зміни для ${curated.name}, не лише ваші пари',
              divider: false,
            ),
          ]),
        ],
        const SizedBox(height: AppSpace.s6),
        const SectionHeader(title: 'Інше'),
        const SizedBox(height: AppSpace.s3),
        card([
          row(
            'surveys',
            p.surveys,
            'Опитування',
            'Нові опитування та готові результати',
          ),
          security,
        ]),
      ],
      _ => [
        const SectionHeader(title: 'Що надсилати'),
        const SizedBox(height: AppSpace.s3),
        card([security]),
      ],
    };

    return [
      const AppAlert(
        message:
            'Push-сповіщення на телефон з\'являться в наступному '
            'оновленні застосунку. Налаштування нижче вже зберігаються, а '
            'всі сповіщення видно в центрі сповіщень.',
      ),
      const SizedBox(height: AppSpace.s6),
      ...categories,
      const SizedBox(height: AppSpace.s6),
      const SectionHeader(
        title: 'Тихі години',
        description: 'Push не надходитимуть уночі',
      ),
      const SizedBox(height: AppSpace.s3),
      card([
        row(
          'quietHoursEnabled',
          p.quietHoursEnabled,
          'Не турбувати вночі',
          role == UserRole.teacher
              ? 'Окрім призначень на заміну та змін на сьогоднішній ранок'
              : 'Окрім змін у розкладі на сьогоднішній ранок',
        ),
        NavListItem(
          icon: LucideIcons.moon,
          label: 'Період',
          value: '${p.quietFrom} – ${p.quietTo}',
          onTap: p.quietHoursEnabled ? pickQuiet : null,
        ),
      ]),
      const SizedBox(height: AppSpace.s4),
      Text(
        'Сповіщення також зберігаються в застосунку — у розділі «Сповіщення» '
        '(дзвіночок на головній).',
        style: AppText.caption.copyWith(color: c.mutedForeground),
      ),
    ];
  }
}

/// `TimeOfDay` → `HH:MM` (формат `UpdateNotificationPreferencesDto`).
String formatClock(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
