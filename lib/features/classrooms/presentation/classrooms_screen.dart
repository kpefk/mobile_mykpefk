import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/plural.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/card_sliver_list.dart';
import '../../../core/widgets/entity_row.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/state_views.dart';
import '../application/classrooms_providers.dart';
import 'classroom_photo.dart';

/// Кабінети (`/classrooms`, усі ролі): пошук за номером, назвою чи
/// завідувачем, картка кабінету.
class ClassroomsScreen extends ConsumerStatefulWidget {
  const ClassroomsScreen({super.key});

  @override
  ConsumerState<ClassroomsScreen> createState() => _ClassroomsScreenState();
}

class _ClassroomsScreenState extends ConsumerState<ClassroomsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final rooms = ref.watch(classroomsProvider);
    final q = _query.trim().toLowerCase();
    final visible = [
      for (final r in rooms.value ?? const [])
        if (q.isEmpty ||
            r.number.toLowerCase().contains(q) ||
            r.name.toLowerCase().contains(q) ||
            (r.headName?.toLowerCase().contains(q) ?? false))
          r,
    ];
    return Scaffold(
      appBar: TopBar(
        title: 'Кабінети',
        subtitle: rooms.hasValue
            ? pluralCount(
                rooms.value!.length,
                'кабінет',
                'кабінети',
                'кабінетів',
              )
            : null,
        onBack: () => backOrHome(context),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(classroomsProvider.future),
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
              sliver: SliverToBoxAdapter(
                child: AppTextField(
                  label: 'Пошук',
                  hint: 'Номер, назва або завідувач',
                  leadingIcon: LucideIcons.search,
                  textInputAction: TextInputAction.search,
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
            ),
            ...rooms.when(
              skipLoadingOnRefresh: true,
              loading: () => const [SliverToBoxAdapter(child: LoadingView())],
              error: (e, _) => [
                SliverToBoxAdapter(
                  child: MessageView.error(
                    e,
                    onRetry: () => ref.invalidate(classroomsProvider),
                  ),
                ),
              ],
              data: (_) => visible.isEmpty
                  ? const [
                      SliverToBoxAdapter(
                        child: MessageView(
                          icon: LucideIcons.doorClosed,
                          title: 'Кабінетів не знайдено',
                        ),
                      ),
                    ]
                  : [
                      CardSliverList(
                        itemCount: visible.length,
                        itemBuilder: (context, i, divider) {
                          final r = visible[i];
                          return EntityRow(
                            title: '${r.title} · ${r.name}',
                            icon: LucideIcons.doorOpen,
                            // Перше фото кабінету (якщо є) — мініатюра.
                            leading: r.photoIds.isEmpty
                                ? null
                                : ClassroomThumbnail(fileId: r.photoIds.first),
                            subtitle: r.headName == null
                                ? 'Завідувача не призначено'
                                : 'Завідувач: ${r.headName}',
                            value: r.capacity == null ? null : '${r.capacity}',
                            divider: divider,
                            onTap: () => context.push(Routes.classroom(r.id)),
                          );
                        },
                      ),
                    ],
            ),
          ],
        ),
      ),
    );
  }
}
