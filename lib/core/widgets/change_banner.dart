import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';

/// Банер змін у розкладі — компонент `ChangeBanner`: фон `warning` 10 %,
/// рамка `warning` 35 %, плитка-іконка, заголовок 14/SemiBold, опис і шеврон.
class ChangeBanner extends StatelessWidget {
  const ChangeBanner({
    super.key,
    required this.title,
    required this.description,
    this.icon = LucideIcons.calendar,
    this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: onTap != null,
      label: '$title. $description',
      excludeSemantics: true,
      child: Material(
        color: c.warning.withValues(alpha: 0.10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: c.warning.withValues(alpha: 0.35)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              spacing: AppSpace.s3,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: c.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: c.warning),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        title,
                        style: AppText.bodyMedium.copyWith(
                          color: c.foreground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        description,
                        style: AppText.caption.copyWith(
                          color: c.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onTap != null)
                  Icon(
                    LucideIcons.chevronRight,
                    size: 20,
                    color: c.mutedForeground,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
