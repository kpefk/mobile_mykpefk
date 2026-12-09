import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/navigation.dart';
import '../../../app/navigation_widgets.dart';
import '../../../app/personal_access.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/list_item_nav.dart';
import '../../../core/widgets/main_app_bar.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/application/session_controller.dart';
import '../../auth/domain/app_user.dart';
import '../../profile/presentation/profile_screen.dart' show roleBadgeOf;

/// Вкладка «Ще» (`/more`): усі розділи, доступні ролі й особистому доступу,
/// яких немає на нижній панелі, — згруповані як сайдбар вебу
/// (Загальне / Для викладачів / Управління).
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final user = ref.watch(sessionProvider.select((s) => s.value));
    final access = ref.watch(personalAccessProvider);
    final menu = user == null
        ? const <NavSection, List<NavItem>>{}
        : moreMenuFor(user.role, access);
    final teaching =
        user != null && user.role != UserRole.teacher && user.hasTeacherProfile;

    return Scaffold(
      appBar: MainAppBar(
        title: 'Ще',
        subtitle: user == null ? null : roleBadgeOf(user.role).$1,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.s2,
          AppSpace.screen,
          AppSpace.s6,
        ),
        children: [
          if (teaching) ...[
            Text(
              'До акаунта прив\'язано картку викладача — доступні й '
              'розділи «Для викладачів».',
              style: AppText.caption.copyWith(color: c.mutedForeground),
            ),
            const SizedBox(height: AppSpace.s4),
          ],
          for (final MapEntry(key: section, value: items) in menu.entries) ...[
            SectionHeader(title: section.label),
            const SizedBox(height: AppSpace.s3),
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s4,
                vertical: AppSpace.s1,
              ),
              child: Column(
                children: [
                  for (final item in items)
                    NavListItem(
                      icon: item.icon,
                      label: item.label,
                      onTap: () => openNavItem(context, item),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s6),
          ],
        ],
      ),
    );
  }
}
