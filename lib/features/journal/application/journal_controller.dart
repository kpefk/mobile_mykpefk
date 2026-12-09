import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/clock.dart';
import '../../../core/utils/date_format.dart';
import '../../auth/application/session_controller.dart';
import '../data/journal_session_repository.dart';
import '../domain/journal_draft.dart';
import '../domain/lesson_session.dart';

/// Заняття розкладу на дату — ключ сторінки журналу.
@immutable
class JournalKey {
  const JournalKey(this.scheduleEntryId, this.date);

  final String scheduleEntryId;
  final DateTime date;

  @override
  bool operator ==(Object other) =>
      other is JournalKey &&
      other.scheduleEntryId == scheduleEntryId &&
      other.date.isSameDay(date);

  @override
  int get hashCode => Object.hash(scheduleEntryId, date.dateOnly);
}

/// Стан сторінки журналу: чернетка + прапори збереження.
@immutable
class JournalState {
  const JournalState({required this.draft, this.saving = false, this.error});

  final JournalDraft draft;
  final bool saving;

  /// Помилка останнього збереження (після відкату).
  final Object? error;

  JournalState copyWith({
    JournalDraft? draft,
    bool? saving,
    Object? Function()? error,
  }) => JournalState(
    draft: draft ?? this.draft,
    saving: saving ?? this.saving,
    error: error == null ? this.error : error(),
  );
}

/// Сторінка журналу заняття: відкриває (створює) сесію, тримає чернетку,
/// зберігає оптимістично з відкатом при помилці.
final journalControllerProvider = AsyncNotifierProvider.autoDispose
    .family<JournalController, JournalState, JournalKey>(
      JournalController.new,
      retry: (_, _) => null,
    );

class JournalController extends AsyncNotifier<JournalState> {
  JournalController(this.key);

  final JournalKey key;

  JournalSessionRepository get _repo =>
      ref.read(journalSessionRepositoryProvider);

  @override
  Future<JournalState> build() async {
    // Без ref.watch(сесії): POST /attendance/sessions створює сторінку, тож
    // зайвий перезапуск небажаний; після виходу провайдер звільняється сам
    // (autoDispose).
    final session = await ref
        .watch(journalSessionRepositoryProvider)
        .open(key.scheduleEntryId, key.date);
    return JournalState(draft: JournalDraft.fromSession(session));
  }

  void _edit(JournalDraft Function(JournalDraft) f) {
    final s = state.value;
    if (s == null || s.saving || !s.draft.baseline.canEdit) return;
    state = AsyncData(s.copyWith(draft: f(s.draft), error: () => null));
  }

  void cycleStatus(String studentId) => _edit((d) => d.cycleStatus(studentId));

  void setStatus(String studentId, AttendanceStatus status) =>
      _edit((d) => d.setStatus(studentId, status));

  void setGrade(String studentId, int? grade) =>
      _edit((d) => d.setGrade(studentId, grade));

  void markAllPresent() => _edit((d) => d.markAllPresent());

  void setTopic(String topic) => _edit((d) => d.setTopic(topic));

  /// Збереження: чернетка одразу стає «збереженою» (кнопка гасне), запити
  /// йдуть у фоні; якщо сервер відмовив — повертаємо попередній стан
  /// збереження, чернетку лишаємо, показуємо помилку. `true` — успіх.
  Future<bool> save() async {
    final s = state.value;
    if (s == null || s.saving || !s.draft.dirty) return s != null;
    final previous = s.draft.baseline;
    final draft = s.draft;
    state = AsyncData(
      s.copyWith(draft: draft.markSaved(), saving: true, error: () => null),
    );
    try {
      LessonSession result = previous;
      if (draft.topicChanged) {
        result = await _repo.updateTopic(previous.id, draft.topic.trim());
      }
      if (draft.recordsChanged) {
        result = await _repo.saveRecords(previous.id, draft.recordsBody());
      }
      if (!ref.mounted) return true;
      final current = state.value!;
      // Якщо під час збереження нічого не змінювали — беремо стан сервера.
      final next =
          identical(current.draft.rows, draft.rows) &&
              current.draft.topic == draft.topic
          ? JournalDraft.fromSession(result)
          : current.draft;
      state = AsyncData(current.copyWith(draft: next, saving: false));
      return true;
    } on Object catch (e) {
      if (!ref.mounted) return false;
      final current = state.value!;
      state = AsyncData(
        current.copyWith(
          draft: current.draft.rollbackTo(previous),
          saving: false,
          error: () => e,
        ),
      );
      return false;
    }
  }

  /// Перенести відмітки з попереднього заняття групи (чернетка замінюється).
  Future<bool> carryOver() async {
    final s = state.value;
    if (s == null || s.saving) return false;
    state = AsyncData(s.copyWith(saving: true, error: () => null));
    try {
      final result = await _repo.carryOver(s.draft.baseline.id);
      if (!ref.mounted) return true;
      state = AsyncData(JournalState(draft: JournalDraft.fromSession(result)));
      return true;
    } on Object catch (e) {
      if (!ref.mounted) return false;
      state = AsyncData(s.copyWith(saving: false, error: () => e));
      return false;
    }
  }
}

/// Дата для списку занять на вкладці «Журнал» (не пізніше сьогодні).
final journalDateProvider = NotifierProvider<JournalDateNotifier, DateTime>(
  JournalDateNotifier.new,
);

class JournalDateNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => ref.read(clockProvider)().dateOnly;

  void select(DateTime date) {
    final today = ref.read(clockProvider)().dateOnly;
    state = date.isAfter(today) ? today : date.dateOnly;
  }
}

/// Заняття викладача на вибрану дату.
final journalLessonsProvider =
    FutureProvider.family<List<LessonSlot>, DateTime>((ref, date) {
      ref.watch(currentUserIdProvider);
      return ref.watch(journalSessionRepositoryProvider).lessons(date);
    }, retry: (_, _) => null);
