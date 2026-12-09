/// Сповіщення — `src/notifications/dto/notifications.dto.ts` бекенду
/// (гілка `feat/mobile-api`).
library;

/// Категорія — фільтр стрічки (`NOTIFICATION_CATEGORIES`).
enum NotificationCategory {
  schedule,
  grades,
  attendance,
  surveys,
  electives,
  journal,
  security;

  static NotificationCategory? fromApi(Object? v) =>
      values.where((c) => c.name == v).firstOrNull;
}

/// Вигляд `NotificationItem` (Tone у Figma).
enum NotificationTone {
  schedule,
  cancelled,
  substitution,
  grade,
  survey,
  journal,
  attendance,
  security,
}

/// Тон за `NotificationType` (і категорією для невідомих типів).
NotificationTone toneOf(String type, NotificationCategory? category) =>
    switch (type) {
      'SCHEDULE_CANCELLED' => NotificationTone.cancelled,
      'SUBSTITUTION_ASSIGNED' => NotificationTone.substitution,
      'JOURNAL_REMINDER' => NotificationTone.journal,
      'ATTENDANCE_RISK' => NotificationTone.attendance,
      'SURVEY_NEW' => NotificationTone.survey,
      'SECURITY' => NotificationTone.security,
      _ when type.startsWith('SCHEDULE_') => NotificationTone.schedule,
      _ => switch (category) {
        NotificationCategory.grades => NotificationTone.grade,
        NotificationCategory.surveys => NotificationTone.survey,
        NotificationCategory.journal => NotificationTone.journal,
        NotificationCategory.attendance => NotificationTone.attendance,
        NotificationCategory.security => NotificationTone.security,
        _ => NotificationTone.schedule,
      },
    };

/// `NotificationDto`.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.category,
    this.data = const {},
    this.readAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as String,
        type: json['type'] as String? ?? '',
        category: NotificationCategory.fromApi(json['category']),
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        data: {
          if (json['data'] is Map)
            for (final e in (json['data'] as Map).entries)
              if (e.value != null) e.key.toString(): e.value.toString(),
        },
        readAt: json['readAt'] is String
            ? DateTime.tryParse(json['readAt'] as String)?.toLocal()
            : null,
        createdAt:
            DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );

  final String id;
  final String type;
  final NotificationCategory? category;
  final String title;
  final String body;

  /// Deep-link: `route` + ідентифікатори (усі значення — рядки).
  final Map<String, String> data;
  final DateTime? readAt;
  final DateTime createdAt;

  bool get unread => readAt == null;

  NotificationTone get tone => toneOf(type, category);

  AppNotification markRead(DateTime at) => AppNotification(
    id: id,
    type: type,
    category: category,
    title: title,
    body: body,
    data: data,
    readAt: readAt ?? at,
    createdAt: createdAt,
  );

  AppNotification markUnread() => AppNotification(
    id: id,
    type: type,
    category: category,
    title: title,
    body: body,
    data: data,
    createdAt: createdAt,
  );
}

/// `NotificationPageDto`.
class NotificationPage {
  const NotificationPage({
    required this.items,
    required this.unreadCount,
    this.nextCursor,
  });

  factory NotificationPage.fromJson(Map<String, dynamic> json) =>
      NotificationPage(
        items: [
          for (final i in (json['items'] as List? ?? const []))
            AppNotification.fromJson(Map<String, dynamic>.from(i as Map)),
        ],
        nextCursor: json['nextCursor'] as String?,
        unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      );

  final List<AppNotification> items;
  final String? nextCursor;

  /// Непрочитані в усій стрічці (не лише в категорії).
  final int unreadCount;
}

/// Група стрічки за датою (`Group header`).
enum NotificationDay { today, yesterday, earlier }

NotificationDay dayOf(DateTime createdAt, DateTime now) {
  final d = DateTime(createdAt.year, createdAt.month, createdAt.day);
  final today = DateTime(now.year, now.month, now.day);
  if (!d.isBefore(today)) return NotificationDay.today;
  if (d == DateTime(now.year, now.month, now.day - 1)) {
    return NotificationDay.yesterday;
  }
  return NotificationDay.earlier;
}

/// `NotificationPreferencesDto`.
class NotificationPreferences {
  const NotificationPreferences({
    this.schedule = true,
    this.grades = true,
    this.showGradeValue = false,
    this.attendance = true,
    this.surveys = true,
    this.electives = true,
    this.journalReminder = true,
    this.curatorAttendance = true,
    this.curatorGroupSchedule = false,
    this.quietHoursEnabled = true,
    this.quietFrom = '22:00',
    this.quietTo = '07:00',
    this.journalReminderTime = '18:00',
  });

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    const d = NotificationPreferences();
    bool b(String k, bool def) => json[k] is bool ? json[k] as bool : def;
    String s(String k, String def) =>
        json[k] is String ? json[k] as String : def;
    return NotificationPreferences(
      schedule: b('schedule', d.schedule),
      grades: b('grades', d.grades),
      showGradeValue: b('showGradeValue', d.showGradeValue),
      attendance: b('attendance', d.attendance),
      surveys: b('surveys', d.surveys),
      electives: b('electives', d.electives),
      journalReminder: b('journalReminder', d.journalReminder),
      curatorAttendance: b('curatorAttendance', d.curatorAttendance),
      curatorGroupSchedule: b('curatorGroupSchedule', d.curatorGroupSchedule),
      quietHoursEnabled: b('quietHoursEnabled', d.quietHoursEnabled),
      quietFrom: s('quietFrom', d.quietFrom),
      quietTo: s('quietTo', d.quietTo),
      journalReminderTime: s('journalReminderTime', d.journalReminderTime),
    );
  }

  final bool schedule;
  final bool grades;
  final bool showGradeValue;
  final bool attendance;
  final bool surveys;
  final bool electives;
  final bool journalReminder;
  final bool curatorAttendance;
  final bool curatorGroupSchedule;
  final bool quietHoursEnabled;
  final String quietFrom;
  final String quietTo;
  final String journalReminderTime;

  Map<String, Object> toJson() => {
    'schedule': schedule,
    'grades': grades,
    'showGradeValue': showGradeValue,
    'attendance': attendance,
    'surveys': surveys,
    'electives': electives,
    'journalReminder': journalReminder,
    'curatorAttendance': curatorAttendance,
    'curatorGroupSchedule': curatorGroupSchedule,
    'quietHoursEnabled': quietHoursEnabled,
    'quietFrom': quietFrom,
    'quietTo': quietTo,
    'journalReminderTime': journalReminderTime,
  };

  /// Копія з одним полем [key] = [value] (ключі — як у DTO).
  NotificationPreferences withField(String key, Object value) {
    final json = toJson()..[key] = value;
    return NotificationPreferences.fromJson(json);
  }
}
