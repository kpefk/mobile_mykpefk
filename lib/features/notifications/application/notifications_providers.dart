import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/clock.dart';
import '../../auth/application/session_controller.dart';
import '../data/notifications_repository.dart';
import '../domain/app_notification.dart';

/// Кількість непрочитаних для бейджа дзвіночка. `null` — невідомо (сервер
/// без сповіщень або помилка): бейдж просто не показується.
final unreadCountProvider = FutureProvider<int?>((ref) async {
  if (ref.watch(currentUserIdProvider) == null) return null;
  try {
    return await ref.watch(notificationsRepositoryProvider).unreadCount();
  } on Object {
    return null;
  }
}, retry: (_, _) => null);

/// Стрічка однієї категорії (`null` — усі).
@immutable
class NotificationFeed {
  const NotificationFeed({
    required this.items,
    required this.unreadCount,
    this.nextCursor,
    this.loadingMore = false,
    this.loadMoreError,
  });

  final List<AppNotification> items;
  final String? nextCursor;
  final int unreadCount;
  final bool loadingMore;
  final Object? loadMoreError;

  bool get hasMore => nextCursor != null;

  NotificationFeed copyWith({
    List<AppNotification>? items,
    String? Function()? nextCursor,
    int? unreadCount,
    bool? loadingMore,
    Object? Function()? loadMoreError,
  }) => NotificationFeed(
    items: items ?? this.items,
    nextCursor: nextCursor == null ? this.nextCursor : nextCursor(),
    unreadCount: unreadCount ?? this.unreadCount,
    loadingMore: loadingMore ?? this.loadingMore,
    loadMoreError: loadMoreError == null ? this.loadMoreError : loadMoreError(),
  );
}

final notificationFeedProvider = AsyncNotifierProvider.autoDispose
    .family<
      NotificationFeedController,
      NotificationFeed,
      NotificationCategory?
    >(NotificationFeedController.new, retry: (_, _) => null);

/// Курсорна стрічка: перша сторінка, догрузка, позначення прочитаними
/// (оптимістично, з відкатом при помилці).
class NotificationFeedController extends AsyncNotifier<NotificationFeed> {
  NotificationFeedController(this.category);

  final NotificationCategory? category;

  NotificationsRepository get _repo =>
      ref.read(notificationsRepositoryProvider);

  @override
  Future<NotificationFeed> build() async {
    ref.watch(currentUserIdProvider);
    final page = await ref
        .watch(notificationsRepositoryProvider)
        .list(category: category);
    return NotificationFeed(
      items: page.items,
      nextCursor: page.nextCursor,
      unreadCount: page.unreadCount,
    );
  }

  /// Наступна сторінка (якщо є й ще не вантажиться).
  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || !s.hasMore || s.loadingMore) return;
    state = AsyncData(s.copyWith(loadingMore: true, loadMoreError: () => null));
    try {
      final page = await _repo.list(cursor: s.nextCursor, category: category);
      if (!ref.mounted) return;
      final current = state.value!;
      final known = {for (final i in current.items) i.id};
      state = AsyncData(
        current.copyWith(
          items: [
            ...current.items,
            ...page.items.where((i) => !known.contains(i.id)),
          ],
          nextCursor: () => page.nextCursor,
          unreadCount: page.unreadCount,
          loadingMore: false,
        ),
      );
    } on Object catch (e) {
      if (!ref.mounted) return;
      state = AsyncData(
        state.value!.copyWith(loadingMore: false, loadMoreError: () => e),
      );
    }
  }

  /// Позначити прочитаним. Повертає `false`, якщо сервер відмовив (стан
  /// відкочено).
  Future<bool> markRead(String id) async {
    final s = state.value;
    if (s == null) return false;
    final item = s.items.where((i) => i.id == id).firstOrNull;
    if (item == null || !item.unread) return true;
    final now = ref.read(clockProvider)();
    state = AsyncData(
      s.copyWith(
        items: [for (final i in s.items) i.id == id ? i.markRead(now) : i],
        unreadCount: (s.unreadCount - 1).clamp(0, 1 << 30),
      ),
    );
    try {
      await _repo.markRead(id);
      ref.invalidate(unreadCountProvider);
      return true;
    } on Object {
      if (!ref.mounted) return false;
      final current = state.value!;
      state = AsyncData(
        current.copyWith(
          items: [
            for (final i in current.items) i.id == id ? i.markUnread() : i,
          ],
          unreadCount: current.unreadCount + 1,
        ),
      );
      return false;
    }
  }

  /// «Прочитати всі». Повертає `false` при помилці (стан відкочено).
  Future<bool> markAllRead() async {
    final s = state.value;
    if (s == null || s.unreadCount == 0) return true;
    final now = ref.read(clockProvider)();
    state = AsyncData(
      s.copyWith(
        items: [for (final i in s.items) i.markRead(now)],
        unreadCount: 0,
      ),
    );
    try {
      await _repo.markAllRead();
      ref.invalidate(unreadCountProvider);
      return true;
    } on Object {
      if (!ref.mounted) return false;
      state = AsyncData(s);
      return false;
    }
  }
}

final notificationPreferencesProvider =
    AsyncNotifierProvider.autoDispose<
      NotificationPreferencesController,
      NotificationPreferences
    >(NotificationPreferencesController.new, retry: (_, _) => null);

/// Налаштування: перемикач змінюється одразу, при помилці — відкат поля.
class NotificationPreferencesController
    extends AsyncNotifier<NotificationPreferences> {
  @override
  Future<NotificationPreferences> build() {
    ref.watch(currentUserIdProvider);
    return ref.watch(notificationsRepositoryProvider).preferences();
  }

  /// Змінити поле [key] (ключ `UpdateNotificationPreferencesDto`).
  /// Кидає помилку сервера після відкату — екран показує повідомлення.
  Future<void> set(String key, Object value) async {
    final before = state.value;
    if (before == null) return;
    final old = before.toJson()[key];
    state = AsyncData(before.withField(key, value));
    try {
      final saved = await ref
          .read(notificationsRepositoryProvider)
          .updatePreferences({key: value});
      if (!ref.mounted) return;
      // Інші поля могли змінитися паралельно — беремо лише це поле з сервера.
      final serverValue = saved.toJson()[key];
      state = AsyncData(state.value!.withField(key, serverValue ?? value));
    } on Object {
      if (ref.mounted && old != null) {
        state = AsyncData(state.value!.withField(key, old));
      }
      rethrow;
    }
  }
}
