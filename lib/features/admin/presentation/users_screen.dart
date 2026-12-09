import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/utils/plural.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/filter_chip.dart';
import '../../../core/widgets/main_app_bar.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/user_row.dart';
import '../../profile/presentation/profile_screen.dart' show roleBadgeOf;
import '../../settings/presentation/coming_soon_screen.dart';
import '../application/admin_providers.dart';
import '../domain/admin_models.dart';

/// «Admin / Користувачі»: пошук за ПІБ або email, фільтри за роллю й
/// статусом, список `UserRow`. Бекенд віддає всіх одним запитом —
/// фільтрація на клієнті, рядки будуються ліниво під час прокрутки.
class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key, this.initialFilter});

  final UsersFilter? initialFilter;

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  late UsersFilter _filter = widget.initialFilter ?? UsersFilter.all;
  String _query = '';

  @override
  void didUpdateWidget(UsersScreen old) {
    super.didUpdateWidget(old);
    final f = widget.initialFilter;
    if (f != null && f != old.initialFilter) setState(() => _filter = f);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final users = ref.watch(adminUsersProvider);
    final all = users.value ?? const <AdminUser>[];
    final counts = countByFilter(all);
    final visible = filterUsers(all, filter: _filter, query: _query);
    final chips = [
      ...UsersFilter.chips,
      if (_filter == UsersFilter.neverLoggedIn) UsersFilter.neverLoggedIn,
    ];

    return Scaffold(
      appBar: MainAppBar(
        title: 'Користувачі',
        subtitle: users.hasValue
            ? '${formatCount(all.length)} ${plural(all.length, 'акаунт', 'акаунти', 'акаунтів')}'
            : null,
        action: AppBarAction(
          icon: LucideIcons.userPlus,
          tooltip: 'Створити користувача',
          onPressed: () => showWebOnly(context, 'Створення користувача'),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(adminUsersProvider.future),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screen,
                AppSpace.s2,
                AppSpace.screen,
                AppSpace.s4,
              ),
              sliver: SliverList.list(
                children: [
                  AppTextField(
                    label: 'Пошук',
                    hint: 'ПІБ або email',
                    leadingIcon: LucideIcons.search,
                    textInputAction: TextInputAction.search,
                    onChanged: (v) => setState(() => _query = v),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      spacing: AppSpace.s2,
                      children: [
                        for (final f in chips)
                          AppFilterChip(
                            label: f.label,
                            count: users.hasValue ? counts[f] : null,
                            active: f == _filter,
                            onTap: () => setState(() => _filter = f),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            ...users.when(
              skipLoadingOnRefresh: true,
              loading: () => const [SliverToBoxAdapter(child: LoadingView())],
              error: (e, _) => [
                SliverToBoxAdapter(
                  child: MessageView.error(
                    e,
                    onRetry: () => ref.invalidate(adminUsersProvider),
                  ),
                ),
              ],
              data: (_) => visible.isEmpty
                  ? [
                      SliverToBoxAdapter(
                        child: MessageView(
                          icon: LucideIcons.userSearch,
                          title: 'Нікого не знайдено',
                          message: _query.isEmpty
                              ? 'У цій категорії користувачів немає.'
                              : 'Спробуйте інше прізвище або email.',
                        ),
                      ),
                    ]
                  : [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpace.screen,
                          0,
                          AppSpace.screen,
                          AppSpace.s6,
                        ),
                        sliver: DecoratedSliver(
                          decoration: BoxDecoration(
                            color: c.card,
                            borderRadius: BorderRadius.circular(AppRadius.xl),
                            border: Border.all(color: c.border),
                          ),
                          sliver: SliverPadding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.s4,
                              vertical: AppSpace.s1,
                            ),
                            sliver: SliverList.builder(
                              itemCount: visible.length,
                              itemBuilder: (context, i) => _row(
                                context,
                                visible[i],
                                divider: i < visible.length - 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, AdminUser u, {required bool divider}) {
    final (label, tone) = roleBadgeOf(u.role);
    return UserRow(
      name: u.displayName,
      roleLabel: label,
      roleTone: tone,
      meta: userRowMeta(u),
      active: u.isActive,
      divider: divider,
      onTap: () => context.push(Routes.user(u.id)),
    );
  }
}

/// Мета рядка: email, а для деактивованого — `Деактивований · 12.11.2026`
/// (дата — остання зміна запису, `updatedAt`).
String userRowMeta(AdminUser u) {
  if (u.isActive) return u.email;
  final d = u.updatedAt;
  return d == null
      ? 'Деактивований'
      : 'Деактивований · ${DateFormat('dd.MM.yyyy').format(d)}';
}
