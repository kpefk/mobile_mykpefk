import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/utils/plural.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/card_sliver_list.dart';
import '../../../core/widgets/entity_row.dart';
import '../../../core/widgets/filter_chip.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/state_views.dart';
import '../application/groups_providers.dart';
import '../domain/college_group.dart';

/// Групи (`/groups[?filter=active|noCurator|archived]`) — для адміністрації
/// й диспетчера: пошук, фільтри з лічильниками, картка групи. Призначення
/// куратора — у вебкабінеті.
class GroupsScreen extends ConsumerStatefulWidget {
  const GroupsScreen({super.key, this.initialFilter});

  final GroupsFilter? initialFilter;

  @override
  ConsumerState<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends ConsumerState<GroupsScreen> {
  late GroupsFilter _filter = widget.initialFilter ?? GroupsFilter.active;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final groups = ref.watch(allGroupsProvider);
    final all = groups.value ?? const <CollegeGroup>[];
    final q = _query.trim().toLowerCase();
    final visible = [
      for (final g in all)
        if (_filter.matches(g) &&
            (q.isEmpty ||
                g.name.toLowerCase().contains(q) ||
                (g.curator?.fullName.toLowerCase().contains(q) ?? false)))
          g,
    ];
    final counts = {
      for (final f in GroupsFilter.values) f: all.where(f.matches).length,
    };

    return Scaffold(
      appBar: TopBar(
        title: 'Групи',
        subtitle: groups.hasValue
            ? '${formatCount(counts[GroupsFilter.active]!)} '
                  '${plural(counts[GroupsFilter.active]!, 'активна', 'активні', 'активних')}'
            : null,
        onBack: () => backOrHome(context),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(allGroupsProvider.future),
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
                    hint: 'Назва групи або куратор',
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
                        for (final f in GroupsFilter.values)
                          AppFilterChip(
                            label: f.label,
                            count: groups.hasValue ? counts[f] : null,
                            active: f == _filter,
                            onTap: () => setState(() => _filter = f),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            ...groups.when(
              skipLoadingOnRefresh: true,
              loading: () => const [SliverToBoxAdapter(child: LoadingView())],
              error: (e, _) => [
                SliverToBoxAdapter(
                  child: MessageView.error(
                    e,
                    onRetry: () => ref.invalidate(allGroupsProvider),
                  ),
                ),
              ],
              data: (_) => visible.isEmpty
                  ? [
                      SliverToBoxAdapter(
                        child: MessageView(
                          icon: LucideIcons.users,
                          title: 'Груп не знайдено',
                          message: _query.isEmpty
                              ? 'У цій категорії груп немає.'
                              : 'Спробуйте іншу назву.',
                        ),
                      ),
                    ]
                  : [
                      CardSliverList(
                        itemCount: visible.length,
                        itemBuilder: (context, i, divider) =>
                            _row(visible[i], divider),
                      ),
                    ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(CollegeGroup g, bool divider) => EntityRow(
    title: g.name,
    icon: LucideIcons.users,
    subtitle: g.curator == null
        ? (g.archived ? 'В архіві' : 'Без куратора')
        : 'Куратор: ${g.curator!.fullName}',
    warning: g.curator == null && !g.archived,
    muted: g.archived,
    value: '${g.studentsCount}',
    divider: divider,
    onTap: () => context.push(Routes.groupCard(g.id)),
  );
}
