import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Верхня панель головних екранів — компонент `AppBar` без кнопки «назад»
/// (`Show back=false`): підзаголовок `Caption`, заголовок `Heading/H2` і
/// необов'язкова кнопка дії 44×44 праворуч. Варіант із «назад» — [TopBar].
class MainAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MainAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;

  /// Зазвичай [AppBarAction].
  final Widget? action;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.background,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 60,
          child: Padding(
            padding: const EdgeInsets.only(
              left: AppSpace.s4,
              right: AppSpace.s3,
            ),
            child: Row(
              spacing: AppSpace.s2,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: AppText.caption.copyWith(
                            color: c.mutedForeground,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: AppText.h2.copyWith(color: c.foreground),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                ?action,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Кнопка-іконка панелі — компонент `IconButton` (44×44, радіус 10, іконка 20).
class AppBarAction extends StatelessWidget {
  const AppBarAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badge,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Лічильник на іконці (непрочитані сповіщення); `null` або 0 — без бейджа.
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final count = badge ?? 0;
    return Semantics(
      button: true,
      label: count > 0 ? '$tooltip, непрочитаних: $count' : tooltip,
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: SizedBox.square(
          dimension: AppSpace.tapTarget,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Icon(icon, size: 20, color: c.foreground),
              if (count > 0)
                Positioned(
                  top: 6,
                  right: 4,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 16),
                    height: 16,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.destructive,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      border: Border.all(color: c.background, width: 1.5),
                    ),
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      style: AppText.labelTab.copyWith(
                        color: c.primaryForeground,
                        fontSize: 10,
                        height: 1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
