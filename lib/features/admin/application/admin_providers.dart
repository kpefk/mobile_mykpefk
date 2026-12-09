import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/session_controller.dart';
import '../data/admin_repository.dart';
import '../domain/admin_models.dart';

final adminStatsProvider = FutureProvider<AdminStats>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(adminRepositoryProvider).stats();
}, retry: (_, _) => null);

final adminUsersProvider = FutureProvider<List<AdminUser>>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(adminRepositoryProvider).users();
}, retry: (_, _) => null);

final adminUserProvider = FutureProvider.autoDispose.family<AdminUser, String>((
  ref,
  id,
) {
  ref.watch(currentUserIdProvider);
  return ref.watch(adminRepositoryProvider).user(id);
}, retry: (_, _) => null);

/// Дії картки користувача.
enum AdminAction { resetPassword, resetTwoFactor, deactivate, activate }

/// Виконує дію і оновлює картку, список і лічильники головної.
final adminActionsProvider = Provider<AdminActions>(AdminActions.new);

class AdminActions {
  AdminActions(this._ref);

  final Ref _ref;

  Future<void> run(AdminAction action, String userId) async {
    final repo = _ref.read(adminRepositoryProvider);
    switch (action) {
      case AdminAction.resetPassword:
        await repo.resetPassword(userId);
      case AdminAction.resetTwoFactor:
        await repo.resetTwoFactor(userId);
      case AdminAction.deactivate:
        await repo.deactivate(userId);
      case AdminAction.activate:
        await repo.activate(userId);
    }
    _ref
      ..invalidate(adminUserProvider(userId))
      ..invalidate(adminUsersProvider)
      ..invalidate(adminStatsProvider);
  }
}
