import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';
import 'avatar.dart';
import 'role_badge.dart';

/// Рядок користувача — компонент `UserRow` (Status = Active / Inactive):
/// аватар 40 з крапкою статусу 12 px, ПІБ `Body/Medium`, бейдж ролі й мета
/// `Caption` (email; для деактивованого — червоним), шеврон. Нижня рамка.
class UserRow extends StatelessWidget {
  const UserRow({
    super.key,
    required this.name,
    required this.roleLabel,
    required this.roleTone,
    required this.meta,
    required this.active,
    this.onTap,
    this.divider = true,
  });

  final String name;
  final String roleLabel;
  final RoleBadgeTone roleTone;
  final String meta;
  final bool active;
  final VoidCallback? onTap;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: onTap != null,
      label: '$name, $roleLabel, ${active ? 'активний' : 'деактивований'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
          decoration: BoxDecoration(
            border: divider
                ? Border(bottom: BorderSide(color: c.border))
                : null,
          ),
          child: Row(
            spacing: AppSpace.s3,
            children: [
              SizedBox.square(
                dimension: 40,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AppAvatar(initials: AppAvatar.initialsOf(name), size: 40),
                    Positioned(
                      right: -1,
                      bottom: -1,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: active ? c.success : c.mutedForeground,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.card, width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.s1,
                  children: [
                    Text(
                      name,
                      style: AppText.bodyMedium.copyWith(
                        color: active ? c.foreground : c.mutedForeground,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Row(
                      spacing: AppSpace.s2,
                      children: [
                        Flexible(
                          child: RoleBadge(label: roleLabel, tone: roleTone),
                        ),
                        Expanded(
                          child: Text(
                            meta,
                            style: AppText.caption.copyWith(
                              color: active ? c.mutedForeground : c.destructive,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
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
