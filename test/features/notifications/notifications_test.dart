import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mykpefk/core/api/api_exception.dart';
import 'package:mobile_mykpefk/features/auth/application/session_controller.dart';
import 'package:mobile_mykpefk/features/notifications/application/notifications_providers.dart';
import 'package:mobile_mykpefk/features/notifications/domain/app_notification.dart';
import 'package:mobile_mykpefk/features/notifications/domain/notification_route.dart';

import '../../support/fakes.dart';
import '../../support/notification_fixtures.dart';

void main() {
  group('розбір DTO', () {
    test('NotificationPageDto і NotificationDto', () {
      final page = NotificationPage.fromJson({
        'items': allNotifications().take(5).toList(),
        'nextCursor': 'n05',
        'unreadCount': 3,
      });
      expect(page.items, hasLength(5));
      expect(page.nextCursor, 'n05');
      expect(page.unreadCount, 3);
      final n = page.items.first;
      expect(n.type, 'SCHEDULE_ROOM_CHANGE');
      expect(n.category, NotificationCategory.schedule);
      expect(n.unread, isTrue);
      expect(n.data['entryId'], 'e2');
      expect(n.createdAt, DateTime.utc(2026, 12, 8, 7, 5).toLocal());
      expect(page.items[3].unread, isFalse);
    });

    test('тон за типом', () {
      expect(toneOf('SCHEDULE_CANCELLED', null), NotificationTone.cancelled);
      expect(toneOf('SCHEDULE_MOVED', null), NotificationTone.schedule);
      expect(toneOf('SCHEDULE_PUBLISHED', null), NotificationTone.schedule);
      expect(toneOf('SUBSTITUTION_ASSIGNED', null), NotificationTone.substitution);
      expect(toneOf('JOURNAL_REMINDER', null), NotificationTone.journal);
      expect(toneOf('ATTENDANCE_RISK', null), NotificationTone.attendance);
      expect(toneOf('SURVEY_NEW', null), NotificationTone.survey);
      expect(toneOf('SECURITY', null), NotificationTone.security);
      expect(
        toneOf('GRADE_NEW', NotificationCategory.grades),
        NotificationTone.grade,
      );
    });

    test('групи «Сьогодні / Вчора / Раніше»', () {
      final now = DateTime(2026, 12, 8, 9);
      expect(dayOf(DateTime(2026, 12, 8, 0, 1), now), NotificationDay.today);
      expect(dayOf(DateTime(2026, 12, 7, 23), now), NotificationDay.yesterday);
      expect(dayOf(DateTime(2026, 12, 5), now), NotificationDay.earlier);
    });

    test('NotificationPreferencesDto, часткова зміна', () {
      final p = NotificationPreferences.fromJson(preferencesJson);
      expect(p.quietFrom, '22:00');
      expect(p.curatorGroupSchedule, isFalse);
      final q = p.withField('schedule', false);
      expect(q.schedule, isFalse);
      expect(q.grades, isTrue);
      // Невідомі/відсутні поля — значення за замовчуванням бекенду.
      expect(NotificationPreferences.fromJson(const {}).journalReminderTime, '18:00');
    });
  });

  group('routeForNotification — усі маршрути з README «Сповіщення»', () {
    test('зміна в розкладі → день і заняття', () {
      expect(
        routeForNotification({
          'route': '/schedule',
          'date': '2026-12-09',
          'entryId': 'e3',
          'groupId': 'g',
          'substitutionType': 'CANCELLED',
        }),
        '/schedule?date=2026-12-09&entry=e3',
      );
    });

    test('опубліковано розклад (без дати) → розклад', () {
      expect(
        routeForNotification({'route': '/schedule', 'scheduleId': 's', 'groupId': 'g'}),
        '/schedule',
      );
    });

    test('нагадування про журнал → журнал на дату', () {
      expect(
        routeForNotification({'route': '/journal', 'date': '2026-12-08'}),
        '/journal?date=2026-12-08',
      );
      expect(routeForNotification({'route': '/journal'}), '/journal');
    });

    test('ризик за відвідуваністю — студент і куратор', () {
      expect(
        routeForNotification({'route': '/attendance', 'studentId': 'st'}),
        '/attendance',
      );
      expect(
        routeForNotification({
          'route': '/group/attendance',
          'studentId': 'st',
          'groupId': 'g',
        }),
        '/group/attendance',
      );
    });

    test('безпека → налаштування безпеки', () {
      expect(
        routeForNotification({'route': '/settings/security', 'kind': 'NEW_DEVICE'}),
        '/settings/security',
      );
    });

    test('нове опитування → форма опитування або список', () {
      expect(routeForNotification({'route': '/surveys', 'surveyId': 's-1'}), '/surveys/s-1');
      expect(routeForNotification({'route': '/surveys'}), '/surveys');
      expect(routeForNotification({'route': '/surveys', 'surveyId': '../x?y'}), '/surveys');
    });

    test('невідомі маршрути — без переходу', () {
      expect(routeForNotification({'route': '/evil?x=1'}), isNull);
      expect(routeForNotification(const {}), isNull);
    });

    test('некоректна дата відкидається', () {
      expect(
        routeForNotification({'route': '/schedule', 'date': '9 грудня', 'entryId': 'e'}),
        '/schedule',
      );
    });
  });

  group('стрічка', () {
    Future<(ProviderContainer, FakeNotificationsRepository)> setUpFeed() async {
      final repo = FakeNotificationsRepository();
      final c = ProviderContainer(overrides: fakeOverrides(notifications: repo));
      addTearDown(c.dispose);
      // Сесія вже відома — стрічка будується один раз.
      await c.read(sessionProvider.future);
      c.listen(notificationFeedProvider(null), (_, _) {});
      await c.read(notificationFeedProvider(null).future);
      return (c, repo);
    }

    test('курсорна догрузка без дублікатів', () async {
      final (c, repo) = await setUpFeed();
      var feed = c.read(notificationFeedProvider(null)).value!;
      expect(feed.items, hasLength(20));
      expect(feed.hasMore, isTrue);
      expect(feed.unreadCount, 3);

      await c.read(notificationFeedProvider(null).notifier).loadMore();
      feed = c.read(notificationFeedProvider(null)).value!;
      expect(feed.items, hasLength(25));
      expect(feed.hasMore, isFalse);
      expect(repo.listCalls, [null, 'n20']);
      expect(feed.items.map((i) => i.id).toSet(), hasLength(25));

      // Кінець стрічки — більше запитів немає.
      await c.read(notificationFeedProvider(null).notifier).loadMore();
      expect(repo.listCalls, hasLength(2));
    });

    test('прочитання: одразу, з відкатом при помилці', () async {
      final (c, repo) = await setUpFeed();
      final ctrl = c.read(notificationFeedProvider(null).notifier);
      expect(await ctrl.markRead('n01'), isTrue);
      var feed = c.read(notificationFeedProvider(null)).value!;
      expect(feed.items.first.unread, isFalse);
      expect(feed.unreadCount, 2);

      repo.readError = const ApiException('Сповіщення не знайдено.', statusCode: 404);
      expect(await ctrl.markRead('n02'), isFalse);
      feed = c.read(notificationFeedProvider(null)).value!;
      expect(feed.items[1].unread, isTrue);
      expect(feed.unreadCount, 2);
    });

    test('«Прочитати всі» і відкат', () async {
      final (c, repo) = await setUpFeed();
      final ctrl = c.read(notificationFeedProvider(null).notifier);
      repo.readError = const ApiException('Помилка сервера.', statusCode: 500);
      expect(await ctrl.markAllRead(), isFalse);
      expect(c.read(notificationFeedProvider(null)).value!.unreadCount, 3);

      repo.readError = null;
      expect(await ctrl.markAllRead(), isTrue);
      final feed = c.read(notificationFeedProvider(null)).value!;
      expect(feed.unreadCount, 0);
      expect(feed.items.where((i) => i.unread), isEmpty);
      expect(await c.read(unreadCountProvider.future), 0);
    });

    test('сервер без сповіщень — бейдж прихований', () async {
      final c = ProviderContainer(
        overrides: fakeOverrides(
          notifications: FakeNotificationsRepository(unavailable: true),
        ),
      );
      addTearDown(c.dispose);
      expect(await c.read(unreadCountProvider.future), isNull);
    });
  });

  group('налаштування', () {
    test('перемикач змінюється одразу й відкочується при помилці', () async {
      final repo = FakeNotificationsRepository();
      final c = ProviderContainer(overrides: fakeOverrides(notifications: repo));
      addTearDown(c.dispose);
      await c.read(sessionProvider.future);
      c.listen(notificationPreferencesProvider, (_, _) {});
      await c.read(notificationPreferencesProvider.future);
      final ctrl = c.read(notificationPreferencesProvider.notifier);

      final saving = ctrl.set('schedule', false);
      expect(c.read(notificationPreferencesProvider).value!.schedule, isFalse);
      await saving;
      expect(c.read(notificationPreferencesProvider).value!.schedule, isFalse);

      repo.prefsError = const ApiException('Час має бути у форматі HH:MM.', statusCode: 400);
      await expectLater(ctrl.set('quietFrom', '25:00'), throwsA(isA<ApiException>()));
      expect(c.read(notificationPreferencesProvider).value!.quietFrom, '22:00');
      await expectLater(ctrl.set('grades', false), throwsA(isA<ApiException>()));
      expect(c.read(notificationPreferencesProvider).value!.grades, isTrue);
    });
  });
}
