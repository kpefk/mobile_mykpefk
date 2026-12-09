import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../domain/student_record.dart';
import '../domain/students_query.dart';

/// Шторка фільтрів довідника: чипи значень за полями (кілька в межах поля),
/// «Скинути» й «Показати N». Повертає нові фільтри або `null` (закрито).
Future<StudentFilters?> showStudentFilterSheet(
  BuildContext context, {
  required List<StudentRecord> students,
  required StudentFilters initial,
  required int Function(StudentFilters) countFor,
}) => showModalBottomSheet<StudentFilters>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: context.colors.card,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.x2l)),
  ),
  builder: (context) => FractionallySizedBox(
    heightFactor: 0.9,
    child: _FilterSheet(
      students: students,
      initial: initial,
      countFor: countFor,
    ),
  ),
);

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.students,
    required this.initial,
    required this.countFor,
  });

  final List<StudentRecord> students;
  final StudentFilters initial;
  final int Function(StudentFilters) countFor;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late StudentFilters _draft = widget.initial;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final options = StudentFilterOptions.from(
      widget.students,
      courses: _draft.courses,
    );
    final count = widget.countFor(_draft);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            0,
            AppSpace.screen,
            AppSpace.s3,
          ),
          child: Text(
            'Фільтри',
            style: AppText.h2.copyWith(color: c.foreground),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screen,
              0,
              AppSpace.screen,
              AppSpace.s4,
            ),
            children: [
              for (final field in StudentFilterField.values)
                if (options[field].isNotEmpty) ...[
                  Text(
                    field.label,
                    style: AppText.h3.copyWith(color: c.foreground),
                  ),
                  const SizedBox(height: AppSpace.s3),
                  Wrap(
                    spacing: AppSpace.s2,
                    runSpacing: AppSpace.s2,
                    children: [
                      for (final v in options[field])
                        _OptionChip(
                          label: v,
                          active: _draft.isSelected(field, v),
                          onTap: () =>
                              setState(() => _draft = _draft.toggle(field, v)),
                        ),
                    ],
                  ),
                  if (field == StudentFilterField.group &&
                      _draft.courses.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.s2),
                    Text(
                      'Показано групи обраних курсів.',
                      style: AppText.caption.copyWith(color: c.mutedForeground),
                    ),
                  ],
                  const SizedBox(height: AppSpace.s5),
                ],
            ],
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.border)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screen,
              AppSpace.s3,
              AppSpace.screen,
              AppSpace.s3,
            ),
            child: Row(
              spacing: AppSpace.s3,
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Скинути',
                    variant: AppButtonVariant.outline,
                    onPressed: _draft.isEmpty
                        ? null
                        : () => setState(() => _draft = StudentFilters.empty),
                  ),
                ),
                Expanded(
                  child: AppButton(
                    label: 'Показати $count',
                    leading: const Icon(LucideIcons.check, size: 20),
                    onPressed: () => Navigator.pop(context, _draft),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Шторка вибору сортування.
Future<StudentSort?> showStudentSortSheet(
  BuildContext context,
  StudentSort current,
) => showModalBottomSheet<StudentSort>(
  context: context,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: context.colors.card,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.x2l)),
  ),
  builder: (context) {
    final c = context.colors;
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.screen,
              0,
              AppSpace.screen,
              AppSpace.s2,
            ),
            child: Text(
              'Сортування',
              style: AppText.h2.copyWith(color: c.foreground),
            ),
          ),
          for (final s in StudentSort.values)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpace.screen,
              ),
              title: Text(
                s.label,
                style: AppText.bodyMedium.copyWith(
                  color: s == current ? c.primary : c.foreground,
                ),
              ),
              trailing: s == current
                  ? Icon(LucideIcons.check, size: 20, color: c.primary)
                  : null,
              onTap: () => Navigator.pop(context, s),
            ),
          const SizedBox(height: AppSpace.s3),
        ],
      ),
    );
  },
);

/// Чип значення фільтра — як `AppFilterChip`, але довгі назви (спеціальність)
/// переносяться в межах ширини шторки.
class _OptionChip extends StatelessWidget {
  const _OptionChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width - 2 * AppSpace.screen,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: AppSpace.s2,
          ),
          decoration: BoxDecoration(
            color: active ? c.foreground : c.card,
            borderRadius: BorderRadius.circular(AppRadius.x2l),
            border: active ? null : Border.all(color: c.border),
          ),
          child: Text(
            label,
            style: AppText.bodyMedium.copyWith(
              color: active ? c.background : c.foreground,
            ),
          ),
        ),
      ),
    );
  }
}
