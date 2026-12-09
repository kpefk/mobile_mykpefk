import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Варіанти компонента `AttendanceMark` (Status).
enum AttendanceMarkStatus { present, late, excused, absent }

/// Позначка присутності — компонент `AttendanceMark`: «пігулка» висотою 28
/// з крапкою 6 px і підписом 12/Medium; фон — колір статусу з прозорістю 12 %.
class AttendanceMark extends StatelessWidget {
  const AttendanceMark({super.key, required this.status, this.onTap});

  final AttendanceMarkStatus status;

  /// Якщо задано — позначка є кнопкою (зміна статусу в журналі).
  final VoidCallback? onTap;

  static String labelOf(AttendanceMarkStatus s) => switch (s) {
    AttendanceMarkStatus.present => 'Присутній',
    AttendanceMarkStatus.late => 'Запізнився',
    AttendanceMarkStatus.excused => 'Поважна',
    AttendanceMarkStatus.absent => 'Відсутній',
  };

  static Color colorOf(BuildContext context, AttendanceMarkStatus s) {
    final c = context.colors;
    return switch (s) {
      AttendanceMarkStatus.present => c.success,
      AttendanceMarkStatus.late => c.warning,
      AttendanceMarkStatus.excused => c.primary,
      AttendanceMarkStatus.absent => c.destructive,
    };
  }

  @override
  Widget build(BuildContext context) {
    final color = colorOf(context, status);
    final pill = AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      height: 28,
      padding: const EdgeInsets.only(left: 10, right: AppSpace.s3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          Text(
            labelOf(status),
            style: AppText.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return pill;
    return Semantics(
      button: true,
      label: '${labelOf(status)}. Змінити відмітку',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // Область натискання не менша за 44 px по висоті.
        child: SizedBox(
          height: AppSpace.tapTarget,
          child: Center(child: pill),
        ),
      ),
    );
  }
}
