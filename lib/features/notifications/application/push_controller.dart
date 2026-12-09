import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router.dart';
import '../../../app/routes.dart';
import '../../../core/push/push_messaging.dart';
import '../../auth/application/session_controller.dart';
import '../../auth/domain/app_user.dart';
import '../../schedule/application/schedule_providers.dart';
import '../data/notifications_repository.dart';
import '../domain/notification_route.dart';
import 'notifications_providers.dart';
import 'push_registration.dart';

/// Перехід за location (у застосунку — `GoRouter.go`; у тестах — запис).
final pushNavigatorProvider = Provider<void Function(String location)>(
  (ref) =>
      (location) => ref.read(routerProvider).go(location),
);

/// Куди відкрити push: `routeForNotification(data)`, інакше центр сповіщень.
String pushTarget(Map<String, String> data) =>
    routeForNotification(data) ?? Routes.notifications;

/// Push у застосунку: після входу — дозвіл і реєстрація токена (і при
/// оновленні токена), у відкритому застосунку — показ і оновлення лічильника,
/// натискання — перехід (без сесії — відкладений до входу).
final pushControllerProvider = Provider<PushController>((ref) {
  final controller = PushController(ref);
  ref.listen<AsyncValue<AppUser?>>(
    sessionProvider,
    (_, next) => controller.onSession(next),
    fireImmediately: true,
  );
  ref.onDispose(controller.dispose);
  controller.start();
  return controller;
});

class PushController {
  PushController(this._ref);

  final Ref _ref;
  final _subs = <StreamSubscription<Object?>>[];
  String? _userId;
  bool _permissionAsked = false;

  /// Перехід, що чекає на сесію (push відкрили до входу).
  @visibleForTesting
  String? pending;

  PushMessaging get _push => _ref.read(pushMessagingProvider);

  Future<void> start() async {
    final push = _push;
    _subs
      ..add(push.onTokenRefresh.listen(_onTokenRefresh))
      ..add(push.onForegroundMessage.listen(onForeground))
      ..add(push.onMessageOpenedApp.listen((m) => open(m.data)))
      ..add(push.onLocalTap.listen(open));
    final initial = await push.getInitialMessage();
    if (initial != null) open(initial.data);
  }

  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
  }

  Future<void> _onTokenRefresh(String token) async {
    if (_userId != null) {
      await _ref.read(pushRegistrationProvider).register(token);
    }
  }

  /// Зміна сесії: вхід — дозвіл (раз за запуск) і реєстрація токена;
  /// відкладений перехід виконується, щойно сесія з'явилась.
  Future<void> onSession(AsyncValue<AppUser?> session) async {
    final user = session.value;
    if (user == null) {
      if (!session.isLoading) _userId = null;
      return;
    }
    if (user.id == _userId) return;
    _userId = user.id;
    final target = pending;
    if (target != null) {
      pending = null;
      // Після кадру: спершу маршрутизатор переведе з входу/splash на головну.
      SchedulerBinding.instance
        ..addPostFrameCallback((_) => _ref.read(pushNavigatorProvider)(target))
        ..scheduleFrame();
    }
    final push = _push;
    if (!_permissionAsked) {
      _permissionAsked = true;
      await push.requestPermission();
    }
    final token = await push.getToken();
    if (token != null && _userId == user.id) {
      await _ref.read(pushRegistrationProvider).register(token);
    }
  }

  /// Push прийшов у відкритий застосунок: показати й оновити дані.
  Future<void> onForeground(PushMessage message) async {
    await _push.showForeground(message);
    _ref
      ..invalidate(unreadCountProvider)
      ..invalidate(notificationFeedProvider);
    if (message.data['route'] == Routes.schedule) {
      _ref
        ..invalidate(upcomingScheduleProvider)
        ..invalidate(weekScheduleProvider);
    }
  }

  /// Натискання на push: позначити прочитаним і перейти. Без сесії —
  /// запам'ятати й перейти після входу.
  void open(Map<String, String> data) {
    final target = pushTarget(data);
    final id = data['notificationId'];
    if (_userId == null) {
      pending = target;
      return;
    }
    if (id != null && id.isNotEmpty) {
      unawaited(
        _ref
            .read(notificationsRepositoryProvider)
            .markRead(id)
            .then((_) => _ref.invalidate(unreadCountProvider))
            .catchError((Object _) {}),
      );
    }
    _ref.read(pushNavigatorProvider)(target);
  }
}
