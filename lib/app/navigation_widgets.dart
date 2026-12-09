import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../core/widgets/quick_link.dart';
import '../features/auth/application/session_controller.dart';
import '../features/settings/presentation/coming_soon_screen.dart';
import 'navigation.dart';
import 'personal_access.dart';

/// Відкриває розділ: корінь вкладки — `go` (перемикає гілку), інші —
/// `push` з «назад»; розділ без екрана — пояснення.
void openNavItem(BuildContext context, NavItem item) {
  final route = item.route;
  if (route == null) {
    showUnavailable(context, item.unavailableMessage ?? item.label);
    return;
  }
  item.isShellBranch ? context.go(route) : context.push(route);
}

/// Швидкі переходи головної: з [candidates] показуються лише видимі ролі й
/// особистому доступу (як пункти сайдбару вебу), по два в рядку.
class NavQuickLinks extends ConsumerWidget {
  const NavQuickLinks({
    super.key,
    required this.candidates,
    this.extra = const [],
  });

  final List<NavItem> candidates;

  /// Додаткові переходи (не розділи сайдбару), напр. «Відвідуваність» студента.
  final List<QuickLink> extra;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(sessionProvider.select((s) => s.value?.role));
    final access = ref.watch(personalAccessProvider);
    final links = <Widget>[
      if (role != null)
        for (final item in candidates)
          if (isNavItemVisible(item, role, access))
            QuickLink(
              icon: item.icon,
              label: item.compactLabel,
              onTap: () => openNavItem(context, item),
            ),
      ...extra,
    ];
    return QuickLinksGrid(links: links);
  }
}

/// Сітка швидких переходів по два в рядку.
class QuickLinksGrid extends StatelessWidget {
  const QuickLinksGrid({super.key, required this.links});

  final List<Widget> links;

  @override
  Widget build(BuildContext context) => Column(
    spacing: AppSpace.s3,
    children: [
      for (var i = 0; i < links.length; i += 2)
        Row(
          spacing: AppSpace.s3,
          children: [
            Expanded(child: links[i]),
            Expanded(
              child: i + 1 < links.length
                  ? links[i + 1]
                  : const SizedBox.shrink(),
            ),
          ],
        ),
    ],
  );
}
