import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';

/// Варіанти компонента `ChangeBadge`.
enum ChangeBadgeType { substitution, room, moved, cancelled }

/// Бейдж зміни в розкладі — компонент `ChangeBadge`: іконка 12, текст
/// 12/SemiBold, фон — колір тону з прозорістю 14 %.
class ChangeBadge extends StatelessWidget {
  const ChangeBadge({super.key, required this.type});

  final ChangeBadgeType type;

  static String labelOf(ChangeBadgeType type) => switch (type) {
    ChangeBadgeType.substitution => 'Заміна викладача',
    ChangeBadgeType.room => 'Інша аудиторія',
    ChangeBadgeType.moved => 'Перенесено',
    ChangeBadgeType.cancelled => 'Скасовано',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color color, IconData icon) = switch (type) {
      ChangeBadgeType.substitution => (c.warning, LucideIcons.user),
      ChangeBadgeType.room => (c.warning, LucideIcons.doorOpen),
      ChangeBadgeType.moved => (c.primary, LucideIcons.arrowRight),
      ChangeBadgeType.cancelled => (c.destructive, LucideIcons.circleAlert),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 2, AppSpace.s2, 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s1,
        children: [
          Icon(icon, size: 12, color: color),
          Text(
            labelOf(type),
            style: AppText.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
