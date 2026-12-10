import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/attendance_mark.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/lesson_type_badge.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/student_row_journal.dart';
import '../../schedule/domain/schedule.dart';
import '../../schedule/presentation/schedule_lesson_card.dart';
import '../application/journal_controller.dart';
import '../domain/lesson_session.dart';

/// «Teacher / Журнал заняття»: шапка заняття з темою й лічильниками, список
/// студентів із відмітками (натискання — наступний статус) і оцінками,
/// «Усі присутні» та «Зберегти журнал». Незбережені зміни захищені
/// діалогом під час виходу.
class JournalLessonScreen extends ConsumerStatefulWidget {
  const JournalLessonScreen({super.key, required this.journalKey});

  final JournalKey journalKey;

  @override
  ConsumerState<JournalLessonScreen> createState() =>
      _JournalLessonScreenState();
}

class _JournalLessonScreenState extends ConsumerState<JournalLessonScreen> {
  final _topic = TextEditingController();
  bool _topicSynced = false;

  JournalController get _ctrl =>
      ref.read(journalControllerProvider(widget.journalKey).notifier);

  @override
  void dispose() {
    _topic.dispose();
    super.dispose();
  }

  Future<bool> _save() async {
    final ok = await _ctrl.save();
    if (!mounted) return ok;
    final error = ref
        .read(journalControllerProvider(widget.journalKey))
        .value
        ?.error;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok ? 'Журнал збережено' : 'Не збережено: ${errorMessageOf(error!)}',
          ),
        ),
      );
    return ok;
  }

  Future<void> _pickGrade(JournalRow row, int gradeMax) async {
    final c = context.colors;
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.x2l),
        ),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              Text(
                row.fullName,
                style: AppText.h3.copyWith(color: c.foreground),
              ),
              Wrap(
                spacing: AppSpace.s2,
                runSpacing: AppSpace.s2,
                children: [
                  for (var g = gradeMin; g <= gradeMax; g++)
                    _GradeChoice(
                      value: g,
                      selected: row.grade == g,
                      onTap: () => Navigator.pop(context, g),
                    ),
                ],
              ),
              AppButton(
                label: 'Зняти оцінку',
                variant: AppButtonVariant.outline,
                onPressed: row.grade == null
                    ? null
                    : () => Navigator.pop(context, 0),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked == null) return;
    _ctrl.setGrade(row.studentId, picked == 0 ? null : picked);
  }

  /// Діалог «незбережені зміни». `true` — можна йти.
  Future<bool> _confirmLeave() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Незбережені зміни'),
        content: const Text('Зберегти відмітки й оцінки перед виходом?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'stay'),
            child: const Text('Скасувати'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'discard'),
            child: const Text('Не зберігати'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'save'),
            child: const Text('Зберегти'),
          ),
        ],
      ),
    );
    switch (choice) {
      case 'discard':
        return true;
      case 'save':
        return _save();
      default:
        return false;
    }
  }

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.journal);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(journalControllerProvider(widget.journalKey));
    final state = async.value;
    final dirty = state?.draft.dirty ?? false;

    if (state != null && !_topicSynced) {
      _topic.text = state.draft.topic;
      _topicSynced = true;
    }

    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmLeave() && mounted) _leave();
      },
      child: Scaffold(
        appBar: TopBar(
          // Системний «назад» обробляє PopScope вище (діалог незбережених змін).
          handleSystemBack: false,
          title: 'Журнал',
          subtitle: state == null
              ? null
              : '${state.draft.baseline.subjectName} · '
                    '${state.draft.baseline.groupName}',
          onBack: () => Navigator.maybePop(context).then((popped) {
            if (!popped && !dirty && mounted) _leave();
          }),
        ),
        bottomNavigationBar: state != null && state.draft.baseline.canEdit
            ? _SaveBar(
                enabled: dirty && !state.saving,
                loading: state.saving,
                onSave: _save,
              )
            : null,
        body: async.when(
          loading: () => const LoadingView(),
          error: (e, _) => Center(
            child: MessageView.error(
              e,
              onRetry: () =>
                  ref.invalidate(journalControllerProvider(widget.journalKey)),
            ),
          ),
          data: (s) => _body(context, s),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, JournalState s) {
    final c = context.colors;
    final d = s.draft;
    final session = d.baseline;
    final kind = LessonKind.fromApi(session.lessonType);
    final tally = d.tally;
    final editable = session.canEdit && !s.saving;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.s2,
        AppSpace.screen,
        AppSpace.s4,
      ),
      children: [
        if (!session.canEdit) ...[
          const AppAlert(
            message:
                'Лише перегляд: журнал можна заповнювати не далі 30 днів '
                'у минуле в межах поточного семестру.',
          ),
          const SizedBox(height: AppSpace.s4),
        ],
        if (s.error != null) ...[
          AppAlert(
            tone: AppAlertTone.error,
            message: 'Зміни не збережено: ${errorMessageOf(s.error!)}',
          ),
          const SizedBox(height: AppSpace.s4),
        ],
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s3,
            children: [
              Row(
                spacing: AppSpace.s2,
                children: [
                  LessonTypeBadge(
                    label: kind.label,
                    tone: ScheduleLessonCard.toneOf(kind),
                  ),
                  Expanded(
                    child: Text(
                      '${session.slotNumber} пара · '
                      '${session.startTime}–${session.endTime}'
                      '${session.subgroupNumber > 0 ? ' · ${session.subgroupNumber} підгр.' : ''}',
                      style: AppText.body.copyWith(color: c.mutedForeground),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              AppTextField(
                label: 'Тема заняття',
                controller: _topic,
                hint: 'Наприклад: Тема 5. Масиви та цикли',
                enabled: editable,
                textCapitalization: TextCapitalization.sentences,
                onChanged: _ctrl.setTopic,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _TallyItem(tally.present, 'присутні', c.success),
                  _TallyItem(tally.late, 'запізн.', c.warning),
                  _TallyItem(tally.excused, 'поважна', c.primary),
                  _TallyItem(tally.absent, 'відсутні', c.destructive),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s4),
        Row(
          children: [
            Expanded(
              child: Text(
                'Студенти · ${d.rows.length}',
                style: AppText.h3.copyWith(color: c.foreground),
              ),
            ),
            if (editable)
              AppButton(
                label: 'Усі присутні',
                variant: AppButtonVariant.ghost,
                expand: false,
                leading: const Icon(LucideIcons.check),
                onPressed: _ctrl.markAllPresent,
              ),
          ],
        ),
        if (editable && session.canCarryOver && !d.dirty)
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: 'Як на попередній парі',
              variant: AppButtonVariant.ghost,
              expand: false,
              leading: const Icon(LucideIcons.copy),
              onPressed: () async {
                final ok = await _ctrl.carryOver();
                if (ok && mounted) _topicSynced = false;
              },
            ),
          ),
        const SizedBox(height: AppSpace.s2),
        if (d.rows.isEmpty)
          const MessageView(
            icon: LucideIcons.users,
            title: 'Студентів немає',
            message: 'У групі (підгрупі) немає активних студентів.',
          )
        else
          AppCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s3,
              vertical: AppSpace.s1,
            ),
            child: Column(
              children: [
                for (var i = 0; i < d.rows.length; i++)
                  StudentJournalRow(
                    name: d.rows[i].fullName,
                    status: markOf(d.rows[i].status),
                    grade: d.rows[i].grade,
                    divider: i < d.rows.length - 1,
                    onMarkTap: editable
                        ? () => _ctrl.cycleStatus(d.rows[i].studentId)
                        : null,
                    onGradeTap: editable
                        ? () => _pickGrade(d.rows[i], session.gradeMax)
                        : null,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Статус бекенду → варіант `AttendanceMark`.
AttendanceMarkStatus markOf(AttendanceStatus s) => switch (s) {
  AttendanceStatus.present => AttendanceMarkStatus.present,
  AttendanceStatus.late => AttendanceMarkStatus.late,
  AttendanceStatus.excused => AttendanceMarkStatus.excused,
  AttendanceStatus.absent => AttendanceMarkStatus.absent,
};

class _TallyItem extends StatelessWidget {
  const _TallyItem(this.value, this.label, this.color);

  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          children: [
            Text('$value', style: AppText.monoValue.copyWith(color: color)),
            Text(
              label,
              style: AppText.caption.copyWith(color: c.mutedForeground),
            ),
          ],
        ),
      ),
    );
  }
}

class _GradeChoice extends StatelessWidget {
  const _GradeChoice({
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final int value;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Оцінка $value',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c.primary : c.background,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: selected ? c.primary : c.input),
          ),
          child: Text(
            '$value',
            style: AppText.monoValue.copyWith(
              color: selected ? c.primaryForeground : c.foreground,
            ),
          ),
        ),
      ),
    );
  }
}

/// Нижня панель дій (`Actions` у макеті) з «Зберегти журнал».
class _SaveBar extends StatelessWidget {
  const _SaveBar({
    required this.enabled,
    required this.loading,
    required this.onSave,
  });

  final bool enabled;
  final bool loading;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.background,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s4,
          AppSpace.s3,
          AppSpace.s4,
          AppSpace.s2,
        ),
        child: AppButton(
          label: 'Зберегти журнал',
          loading: loading,
          onPressed: enabled ? onSave : null,
        ),
      ),
    );
  }
}
