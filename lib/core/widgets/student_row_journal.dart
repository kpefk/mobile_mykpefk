import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'attendance_mark.dart';
import 'avatar.dart';

/// Рядок студента в журналі заняття — компонент `StudentRow/Journal`
/// (Status = Present / Late / Excused / Absent): аватар 36, ПІБ
/// `Body/Medium`, [AttendanceMark] і клітинка оцінки 36×36 (`Mono/Value`,
/// рамка `input`, радіус 8). Відсутнім замість оцінки — «н», з поважної
/// причини — «—».
class StudentJournalRow extends StatelessWidget {
  const StudentJournalRow({
    super.key,
    required this.name,
    required this.status,
    this.grade,
    this.onMarkTap,
    this.onGradeTap,
    this.divider = true,
  });

  final String name;
  final AttendanceMarkStatus status;
  final int? grade;
  final VoidCallback? onMarkTap;
  final VoidCallback? onGradeTap;
  final bool divider;

  String get gradeLabel => switch (status) {
    AttendanceMarkStatus.absent => 'н',
    AttendanceMarkStatus.excused => '—',
    _ => grade?.toString() ?? '',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final gradeEnabled =
        onGradeTap != null &&
        status != AttendanceMarkStatus.absent &&
        status != AttendanceMarkStatus.excused;
    return Container(
      constraints: const BoxConstraints(minHeight: 57),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        border: divider ? Border(bottom: BorderSide(color: c.border)) : null,
      ),
      child: Row(
        spacing: 10,
        children: [
          AppAvatar(initials: AppAvatar.initialsOf(name), size: 36),
          Expanded(
            child: Text(
              name,
              style: AppText.bodyMedium.copyWith(color: c.foreground),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          AttendanceMark(status: status, onTap: onMarkTap),
          Semantics(
            button: gradeEnabled,
            label: grade == null ? 'Оцінка не виставлена' : 'Оцінка $grade',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: gradeEnabled ? onGradeTap : null,
              child: SizedBox.square(
                dimension: AppSpace.tapTarget,
                child: Center(
                  child: Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.background,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: c.input),
                    ),
                    child: Text(
                      gradeLabel,
                      style: AppText.monoValue.copyWith(
                        color: status == AttendanceMarkStatus.absent
                            ? c.destructive
                            : status == AttendanceMarkStatus.excused
                            ? c.mutedForeground
                            : c.foreground,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
