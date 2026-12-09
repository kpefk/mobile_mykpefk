import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mykpefk/app/routes.dart';
import 'package:mobile_mykpefk/core/push/push_channels.dart';
import 'package:mobile_mykpefk/core/push/push_messaging.dart';
import 'package:mobile_mykpefk/features/auth/application/session_controller.dart';
import 'package:mobile_mykpefk/features/auth/domain/app_user.dart';
import 'package:mobile_mykpefk/features/notifications/application/notifications_providers.dart';
import 'package:mobile_mykpefk/features/notifications/application/push_controller.dart';
import 'package:mobile_mykpefk/features/notifications/application/push_registration.dart';

import '../../support/fakes.dart';

/// FCM без Firebase: керовані потоки й лічильники викликів.
class FakePushMessaging implements PushMessaging {
  String? token = 'fcm-token-0123456789';
  PushMessage? initial;
  int permissionRequests = 0;
  final shown = <PushMessage>[];
  final refresh = StreamController<String>.broadcast();
  final foreground = StreamController<PushMessage>.broadcast();
  final opened = StreamController<PushMessage>.broadcast();
  final localTaps = StreamController<Map<String, String>>.broadcast();

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<String?> getToken() async => token;

  @override
  Stream<String> get onTokenRefresh => refresh.stream;

  @override
  Stream<PushMessage> get onForegroundMessage => foreground.stream;

  @override
  Stream<PushMessage> get onMessageOpenedApp => opened.stream;

  @override
  Future<PushMessage?> getInitialMessage() async => initial;

  @override
  Stream<Map<String, String>> get onLocalTap => localTaps.stream;

  @override
  Future<void> showForeground(PushMessage message) async => shown.add(message);
}

/// Сесія, яку тест перемикає вручну (вхід / вихід).
class SwitchableSession extends FakeSession {
  SwitchableSession(super.user);

  void signIn(AppUser u) => state = AsyncData(u);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakePushMessaging push;
  late FakeNotificationsRepository repo;
  late List<String> navigated;

  ProviderContainer container({
    AppUser? user = testStudent,
    FakeSession? session,
    bool unavailable = false,
  }) {
    push = FakePushMessaging();
    repo = FakeNotificationsRepository(unavailable: unavailable);
    navigated = [];
    final c = ProviderContainer(
      overrides: [
        ...fakeOverrides(user: user, session: session, notifications: repo),
        pushMessagingProvider.overrideWithValue(push),
        pushNavigatorProvider.overrideWithValue(navigated.add),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('після входу: дозвіл і реєстрація токена; оновлення токена', () async {
    final c = container();
    c.read(pushControllerProvider);
    await c.read(sessionProvider.future);
    await settle();
    expect(push.permissionRequests, 1);
    expect(repo.devices, ['ANDROID:fcm-token-0123456789:1.0.0']);

    push.refresh.add('fcm-token-refreshed-000');
    await settle();
    expect(repo.devices.last, 'ANDROID:fcm-token-refreshed-000:1.0.0');
    expect(push.permissionRequests, 1);
  });

  test('без сесії токен не реєструється', () async {
    final c = container(user: null);
    c.read(pushControllerProvider);
    await c.read(sessionProvider.future);
    await settle();
    push.refresh.add('fcm-token-refreshed-000');
    await settle();
    expect(repo.devices, isEmpty);
    expect(push.permissionRequests, 0);
  });

  test('вихід: токен видаляється до завершення сесії', () async {
    final c = container();
    c.read(pushControllerProvider);
    await c.read(sessionProvider.future);
    await settle();
    await c.read(pushRegistrationProvider).unregister();
    expect(repo.removed, ['fcm-token-0123456789']);
    expect(c.read(pushRegistrationProvider).registeredToken, isNull);
  });

  test('старий сервер (404): реєстрація й видалення не ламають застосунок', () async {
    final c = container(unavailable: true);
    c.read(pushControllerProvider);
    await c.read(sessionProvider.future);
    await settle();
    expect(c.read(pushRegistrationProvider).registeredToken, isNull);
    await c.read(pushRegistrationProvider).unregister();
  });

  test('натискання на push: прочитано й перехід за route', () async {
    final c = container();
    c.read(pushControllerProvider);
    await c.read(sessionProvider.future);
    await settle();

    push.opened.add(
      const PushMessage(
        data: {
          'notificationId': 'n02',
          'type': 'SCHEDULE_CANCELLED',
          'route': '/schedule',
          'date': '2026-12-09',
          'entryId': 'e3',
        },
      ),
    );
    await settle();
    expect(navigated, ['/schedule?date=2026-12-09&entry=e3']);
    expect(repo.read, ['n02']);

    push.localTaps.add({'route': '/surveys', 'notificationId': 'n03'});
    await settle();
    expect(navigated.last, Routes.surveys);

    push.localTaps.add({'route': '/unknown', 'notificationId': 'n04'});
    await settle();
    expect(navigated.last, Routes.notifications);
  });

  testWidgets('запуск із push до входу: перехід після входу', (tester) async {
    final session = SwitchableSession(null);
    final c = container(user: null, session: session);
    push.initial = const PushMessage(
      data: {'route': '/journal', 'date': '2026-12-08', 'type': 'JOURNAL_REMINDER'},
    );
    c.read(pushControllerProvider);
    await tester.pump();
    await c.read(sessionProvider.future);
    expect(navigated, isEmpty);
    expect(c.read(pushControllerProvider).pending, '/journal?date=2026-12-08');

    session.signIn(testTeacher);
    await tester.pump();
    await tester.pump();
    expect(navigated, ['/journal?date=2026-12-08']);
    expect(repo.devices, hasLength(1));
  });

  test('push у відкритому застосунку: показ і оновлення лічильника', () async {
    final c = container();
    c.read(pushControllerProvider);
    await c.read(sessionProvider.future);
    expect(await c.read(unreadCountProvider.future), 3);

    await c.read(pushControllerProvider).onForeground(
      const PushMessage(
        title: 'Інша аудиторія · 2 пара',
        body: 'Сьогодні Програмування в ауд. 305 замість 214',
        data: {'type': 'SCHEDULE_ROOM_CHANGE', 'route': '/schedule'},
      ),
    );
    expect(push.shown.single.title, 'Інша аудиторія · 2 пара');
    // Лічильник перечитується (провайдер інвалідовано).
    expect(c.read(unreadCountProvider).isLoading, isTrue);
  });

  test('канали Android за категоріями бекенду', () {
    expect(channelForType('SCHEDULE_MOVED').id, 'schedule');
    expect(channelForType('SUBSTITUTION_ASSIGNED').id, 'schedule');
    expect(channelForType('JOURNAL_REMINDER').id, 'journal');
    expect(channelForType('ATTENDANCE_RISK').id, 'attendance');
    expect(channelForType('SURVEY_NEW').id, 'surveys');
    expect(channelForType('SECURITY').id, 'security');
    expect(channelForType(null).id, 'mykpefk_default');
    expect(pushChannels.map((c) => c.id).toSet(), hasLength(pushChannels.length));
  });
}
