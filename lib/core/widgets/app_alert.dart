import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';

enum AppAlertTone { info, error, success }

/// Повідомлення в блоці — компонент `Alert` у Figma (Tone = Info / Error).
class AppAlert extends StatelessWidget {
  const AppAlert({
    super.key,
    required this.message,
    this.tone = AppAlertTone.info,
  });

  final String message;
  final AppAlertTone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color color, IconData icon) = switch (tone) {
      AppAlertTone.info => (c.primary, LucideIcons.info),
      AppAlertTone.error => (c.destructive, LucideIcons.circleAlert),
      AppAlertTone.success => (c.success, LucideIcons.circleCheck),
    };

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s4,
          vertical: AppSpace.s3,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon, size: 18, color: color),
            ),
            Expanded(
              child: Text(message, style: AppText.body.copyWith(color: color)),
            ),
          ],
        ),
      ),
    );
  }
}
