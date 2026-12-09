import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';
import 'avatar.dart';

/// Рядок довідника (група, студент, кабінет, опитування) у стилі [UserRow]:
/// аватар з ініціалами або іконка, назва, підпис і значення праворуч.
class EntityRow extends StatelessWidget {
  const EntityRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.avatarName,
    this.leading,
    this.value,
    this.warning = false,
    this.muted = false,
    this.onTap,
    this.divider = true,
  });

  final String title;
  final String? subtitle;

  /// Іконка в плитці; якщо задано [avatarName] — аватар з ініціалами.
  final IconData? icon;
  final String? avatarName;

  /// Власна плитка ліворуч (напр. мініатюра фото) замість [icon]/аватара.
  final Widget? leading;

  /// Короткий текст праворуч (`92%`, `25`).
  final String? value;

  /// Підпис кольором `warning` (напр. «Без куратора»).
  final bool warning;

  /// Приглушений рядок (архів, неактивний).
  final bool muted;
  final VoidCallback? onTap;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tile =
        leading ??
        (avatarName != null
            ? AppAvatar(initials: AppAvatar.initialsOf(avatarName!), size: 40)
            : icon != null
            ? Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.primaryLight,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Icon(icon, size: 20, color: c.primary),
              )
            : null);
    return Semantics(
      button: onTap != null,
      label: [title, ?subtitle, ?value].join(', '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSpace.tapTarget),
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
          decoration: BoxDecoration(
            border: divider
                ? Border(bottom: BorderSide(color: c.border))
                : null,
          ),
          child: Row(
            spacing: AppSpace.s3,
            children: [
              ?tile,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.s1,
                  children: [
                    Text(
                      title,
                      style: AppText.bodyMedium.copyWith(
                        color: muted ? c.mutedForeground : c.foreground,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: AppText.caption.copyWith(
                          color: warning ? c.warning : c.mutedForeground,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (value != null)
                Text(
                  value!,
                  style: AppText.monoValue.copyWith(
                    color: warning ? c.warning : c.foreground,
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
    );
  }
}
