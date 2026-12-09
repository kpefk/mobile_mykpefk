import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';

/// Тони компонента `NotificationItem` (`71:561`).
enum NotificationItemTone {
  schedule,
  cancelled,
  substitution,
  grade,
  survey,
  journal,
  attendance,
  security,
}

/// Елемент центру сповіщень — компонент `NotificationItem` (8 тонів ×
/// Unread): плитка-іконка 40 (радіус 12), заголовок, час, текст; непрочитане
/// — фон `primary` 5 %, заголовок 14/SemiBold і синя крапка.
class NotificationItem extends StatelessWidget {
  const NotificationItem({
    super.key,
    required this.tone,
    required this.title,
    required this.body,
    required this.time,
    required this.unread,
    this.onTap,
  });

  final NotificationItemTone tone;
  final String title;
  final String body;
  final String time;
  final bool unread;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color color, Color tileBg, IconData icon) = switch (tone) {
      NotificationItemTone.schedule => (
        c.warning,
        c.warning.withValues(alpha: 0.12),
        LucideIcons.calendar,
      ),
      NotificationItemTone.cancelled => (
        c.destructive,
        c.destructive.withValues(alpha: 0.12),
        LucideIcons.circleAlert,
      ),
      NotificationItemTone.substitution => (
        c.warning,
        c.warning.withValues(alpha: 0.12),
        LucideIcons.userPlus,
      ),
      NotificationItemTone.grade => (
        c.success,
        c.success.withValues(alpha: 0.12),
        LucideIcons.chartColumn,
      ),
      NotificationItemTone.survey => (
        c.primary,
        c.primary.withValues(alpha: 0.12),
        LucideIcons.messageSquareText,
      ),
      NotificationItemTone.journal => (
        c.primary,
        c.primary.withValues(alpha: 0.12),
        LucideIcons.clipboardList,
      ),
      NotificationItemTone.attendance => (
        c.destructive,
        c.destructive.withValues(alpha: 0.12),
        LucideIcons.userCheck,
      ),
      NotificationItemTone.security => (
        c.secondaryForeground,
        c.muted,
        LucideIcons.shieldCheck,
      ),
    };
    return Semantics(
      button: onTap != null,
      label: '${unread ? 'Непрочитане. ' : ''}$title. $body. $time',
      excludeSemantics: true,
      child: Material(
        color: unread ? c.primary.withValues(alpha: 0.05) : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s4,
              vertical: 14,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s3,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: tileBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: color),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpace.s1,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpace.s2,
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: AppText.bodyMedium.copyWith(
                                color: c.foreground,
                                fontWeight: unread
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          Text(
                            time,
                            style: AppText.caption.copyWith(
                              color: c.mutedForeground,
                            ),
                          ),
                          if (unread)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: c.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                      Text(
                        body,
                        style: AppText.body.copyWith(color: c.mutedForeground),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
