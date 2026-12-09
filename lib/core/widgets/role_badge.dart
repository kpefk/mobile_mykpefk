import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Варіанти компонента `RoleBadge`.
enum RoleBadgeTone { student, teacher, admin }

/// Бейдж ролі — компонент `RoleBadge`: «пігулка», текст 12/SemiBold, фон —
/// колір тону з прозорістю 12 %.
class RoleBadge extends StatelessWidget {
  const RoleBadge({super.key, required this.label, required this.tone});

  final String label;
  final RoleBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = switch (tone) {
      RoleBadgeTone.student => c.primary,
      RoleBadgeTone.teacher => c.success,
      RoleBadgeTone.admin => c.mutedForeground,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        label,
        style: AppText.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
