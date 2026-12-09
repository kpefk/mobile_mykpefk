import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/session_controller.dart';
import '../data/admin_repository.dart';
import '../domain/admin_models.dart';
import '../domain/user_forms.dart';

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
    _refresh(userId);
  }

  /// Картка, список, лічильники головної й списки незв'язаних записів.
  void _refresh([String? userId]) {
    if (userId != null) _ref.invalidate(adminUserProvider(userId));
    _ref
      ..invalidate(adminUsersProvider)
      ..invalidate(adminStatsProvider)
      ..invalidate(unlinkedStudentsProvider)
      ..invalidate(unlinkedTeachersProvider);
  }

  /// `POST /admin/users`.
  Future<AdminUser> create(CreateUserDraft draft) async {
    final user = await _ref
        .read(adminRepositoryProvider)
        .createUser(draft.toJson());
    _refresh();
    return user;
  }

  /// Зберігає редагування: спершу email/роль (від ролі залежить, чи можна
  /// прив'язати картку викладача), потім картку. Повертає оновленого
  /// користувача; якщо другий крок не вдався, перший уже збережено —
  /// картка й список оновлюються в будь-якому разі.
  Future<AdminUser?> update(AdminUser original, UserUpdatePlan plan) async {
    final repo = _ref.read(adminRepositoryProvider);
    AdminUser? result;
    try {
      if (plan.patch.isNotEmpty) {
        result = await repo.updateUser(original.id, plan.patch);
      }
      switch (plan.teacher) {
        case LinkTeacher(:final teacherId):
          result = await repo.linkTeacher(original.id, teacherId);
        case UnlinkTeacher():
          result = await repo.linkTeacher(original.id, null);
        case KeepTeacher():
          break;
      }
    } finally {
      _refresh(original.id);
      // Власний акаунт: картка викладача змінює меню й доступні розділи.
      if (original.id == _ref.read(currentUserIdProvider)) {
        await _ref.read(sessionProvider.notifier).reload();
      }
    }
    return result;
  }
}

/// Студенти без акаунта — вибір у формі створення.
final unlinkedStudentsProvider =
    FutureProvider.autoDispose<List<UnlinkedStudent>>((ref) {
      ref.watch(currentUserIdProvider);
      return ref.watch(adminRepositoryProvider).unlinkedStudents();
    }, retry: (_, _) => null);

/// Картки викладачів без акаунта — вибір у формах створення й редагування.
final unlinkedTeachersProvider =
    FutureProvider.autoDispose<List<UnlinkedTeacher>>((ref) {
      ref.watch(currentUserIdProvider);
      return ref.watch(adminRepositoryProvider).unlinkedTeachers();
    }, retry: (_, _) => null);
