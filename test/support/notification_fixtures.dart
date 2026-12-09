/// Відповіді `/notifications/*` (`NotificationDto`, `NotificationPageDto`,
/// `NotificationPreferencesDto`) — тексти як у `notification-texts.ts`.
library;

Map<String, dynamic> notificationJson({
  required String id,
  required String type,
  required String category,
  required String title,
  required String body,
  required String createdAt,
  Map<String, String> data = const {},
  String? readAt,
}) => {
  'id': id,
  'type': type,
  'category': category,
  'title': title,
  'body': body,
  'data': data,
  'readAt': readAt,
  'createdAt': createdAt,
  'updatedAt': createdAt,
};

/// 25 сповіщень: перші 3 — непрочитані (сьогодні), далі вчора й раніше.
List<Map<String, dynamic>> allNotifications() => [
  notificationJson(
    id: 'n01',
    type: 'SCHEDULE_ROOM_CHANGE',
    category: 'schedule',
    title: 'Інша аудиторія · сьогодні, 2 пара',
    body: 'Програмування: ауд. 214 → ауд. 305',
    createdAt: '2026-12-08T07:05:00.000Z',
    data: {
      'route': '/schedule',
      'date': '2026-12-08',
      'entryId': 'e2',
      'groupId': 'g-kn21',
      'substitutionType': 'ROOM_CHANGE',
    },
  ),
  notificationJson(
    id: 'n02',
    type: 'SCHEDULE_CANCELLED',
    category: 'schedule',
    title: 'Скасовано · завтра, 3 пара',
    body: 'Англійська мова. Причина: хвороба викладача',
    createdAt: '2026-12-08T06:57:00.000Z',
    data: {'route': '/schedule', 'date': '2026-12-09', 'entryId': 'e3'},
  ),
  notificationJson(
    id: 'n03',
    type: 'SURVEY_NEW',
    category: 'surveys',
    title: 'Нове опитування',
    body: '«Якість викладання: 1 семестр». Відповідь до 15 грудня',
    createdAt: '2026-12-08T06:10:00.000Z',
    data: {'route': '/surveys', 'surveyId': 's1'},
  ),
  notificationJson(
    id: 'n04',
    type: 'SCHEDULE_TEACHER_CHANGE',
    category: 'schedule',
    title: 'Заміна викладача · Пт, 11 грудня',
    body: 'Фізика: веде Петренко В. О. замість Ткачука М. І.',
    createdAt: '2026-12-07T09:02:00.000Z',
    readAt: '2026-12-07T10:00:00.000Z',
    data: {'route': '/schedule', 'date': '2026-12-11', 'entryId': 'e9'},
  ),
  notificationJson(
    id: 'n05',
    type: 'SECURITY',
    category: 'security',
    title: 'Вхід з нового пристрою',
    body: 'iPhone 15 · 5 грудня, 21:14. Якщо це не ви — змініть пароль',
    createdAt: '2026-12-05T19:14:00.000Z',
    readAt: '2026-12-05T20:00:00.000Z',
    data: {'route': '/settings/security', 'kind': 'NEW_DEVICE'},
  ),
  for (var i = 6; i <= 25; i++)
    notificationJson(
      id: 'n${i.toString().padLeft(2, '0')}',
      type: 'SCHEDULE_PUBLISHED',
      category: 'schedule',
      title: 'Опубліковано розклад',
      body: 'Розклад групи КН-21 на 2 семестр',
      createdAt: '2026-12-01T08:${(60 - i).toString().padLeft(2, '0')}:00.000Z',
      readAt: '2026-12-01T09:00:00.000Z',
      data: {'route': '/schedule', 'scheduleId': 'sch1', 'groupId': 'g-kn21'},
    ),
];

const preferencesJson = <String, dynamic>{
  'schedule': true,
  'grades': true,
  'showGradeValue': false,
  'attendance': true,
  'surveys': true,
  'electives': true,
  'journalReminder': true,
  'curatorAttendance': true,
  'curatorGroupSchedule': false,
  'quietHoursEnabled': true,
  'quietFrom': '22:00',
  'quietTo': '07:00',
  'journalReminderTime': '18:00',
};
