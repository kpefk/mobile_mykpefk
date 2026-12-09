import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';

enum NavListItemTone { normal, destructive }

/// Рядок навігації — компонент `ListItem/Nav` (Tone = Default / Destructive):
/// іконка 18 у плитці 36×36 (радіус 10), підпис `Body/Medium`, значення
/// `Body/Default` і шеврон праворуч. Висота 52.
class NavListItem extends StatelessWidget {
  const NavListItem({
    super.key,
    required this.label,
    this.icon,
    this.iconWidget,
    this.value,
    this.chevron = true,
    this.tone = NavListItemTone.normal,
    this.onTap,
  });

  final String label;
  final IconData? icon;

  /// Іконка, якої немає в Lucide (напр. логотип Google).
  final Widget? iconWidget;
  final String? value;
  final bool chevron;
  final NavListItemTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final destructive = tone == NavListItemTone.destructive;
    final fg = destructive ? c.destructive : c.foreground;
    return Semantics(
      button: true,
      label: value == null ? label : '$label, $value',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.only(left: AppSpace.s1),
            child: Row(
              spacing: AppSpace.s3,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: destructive
                        ? c.destructive.withValues(alpha: 0.10)
                        : c.muted,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  alignment: Alignment.center,
                  child: iconWidget ?? Icon(icon, size: 18, color: fg),
                ),
                Expanded(
                  child: Text(
                    label,
                    style: AppText.bodyMedium.copyWith(color: fg),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (value != null)
                  Text(
                    value!,
                    style: AppText.body.copyWith(color: c.mutedForeground),
                  ),
                if (chevron)
                  Icon(
                    LucideIcons.chevronRight,
                    size: 18,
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
