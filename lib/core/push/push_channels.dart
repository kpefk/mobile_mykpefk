/// Канал Android-сповіщень (категорії бекенду, `notification-categories.ts`).
class PushChannel {
  const PushChannel(this.id, this.name, this.description, {this.high = false});

  final String id;
  final String name;
  final String description;

  /// Високий пріоритет (спливає поверх екрана).
  final bool high;
}

/// Канал за замовчуванням — у нього система кладе push, коли застосунок
/// у фоні (`default_notification_channel_id` у AndroidManifest.xml).
const defaultPushChannel = PushChannel(
  'mykpefk_default',
  'Сповіщення MyKPEFK',
  'Усі сповіщення, коли застосунок закритий',
  high: true,
);

const pushChannels = [
  defaultPushChannel,
  PushChannel(
    'schedule',
    'Розклад',
    'Заміни, перенесення, скасування пар',
    high: true,
  ),
  PushChannel('journal', 'Журнал', 'Нагадування заповнити журнал'),
  PushChannel('attendance', 'Відвідуваність', 'Ризик за відвідуваністю'),
  PushChannel('surveys', 'Опитування', 'Нові опитування'),
  PushChannel('grades', 'Оцінки', 'Нові оцінки'),
  PushChannel('electives', 'Вибіркові дисципліни', 'Вибір дисциплін'),
  PushChannel(
    'security',
    'Безпека',
    'Вхід з нового пристрою, зміна пароля чи 2FA',
    high: true,
  ),
];

/// `NotificationType` → категорія (дзеркало `CATEGORY_OF_TYPE` бекенду).
String? categoryOfType(String? type) => switch (type) {
  'SCHEDULE_CANCELLED' ||
  'SCHEDULE_TEACHER_CHANGE' ||
  'SCHEDULE_ROOM_CHANGE' ||
  'SCHEDULE_MOVED' ||
  'SCHEDULE_SUBSTITUTION_REMOVED' ||
  'SCHEDULE_PUBLISHED' ||
  'SUBSTITUTION_ASSIGNED' => 'schedule',
  'JOURNAL_REMINDER' => 'journal',
  'ATTENDANCE_RISK' => 'attendance',
  'SURVEY_NEW' => 'surveys',
  'SECURITY' => 'security',
  _ => null,
};

/// Канал для показу push у відкритому застосунку.
PushChannel channelForType(String? type) {
  final category = categoryOfType(type);
  return pushChannels.where((c) => c.id == category).firstOrNull ??
      defaultPushChannel;
}
