import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/config/env.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/profile_field.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../application/classrooms_providers.dart';
import '../domain/classroom.dart';

/// Картка кабінету (`/classrooms/:id`) або «Мій кабінет» викладача-
/// завідувача (`/classrooms/my`, [mine]). Фото — через публічний проксі
/// бекенду; паспорт (PDF) і редагування — у вебкабінеті (відкриття
/// зовнішніх посилань потребувало б пакета `url_launcher`).
class ClassroomScreen extends ConsumerWidget {
  const ClassroomScreen({super.key, this.classroomId}) : mine = false;

  const ClassroomScreen.mine({super.key}) : classroomId = null, mine = true;

  final String? classroomId;
  final bool mine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<Classroom?> room = mine
        ? ref.watch(myClassroomProvider)
        : ref.watch(classroomProvider(classroomId!));

    Future<Object?> refresh() => mine
        ? ref.refresh(myClassroomProvider.future)
        : ref.refresh(classroomProvider(classroomId!).future);

    return Scaffold(
      appBar: TopBar(
        title: mine
            ? 'Мій кабінет'
            : room.value == null
            ? 'Кабінет'
            : room.value!.title,
        onBack: () =>
            mine ? backOrHome(context) : backOrGo(context, Routes.classrooms),
      ),
      body: RefreshIndicator(
        onRefresh: () => refresh().catchError((_) => null),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.s2,
            AppSpace.screen,
            AppSpace.s6,
          ),
          children: room.when(
            skipLoadingOnRefresh: true,
            loading: () => const [LoadingView()],
            error: (e, _) => [
              MessageView.error(
                e,
                onRetry: () => mine
                    ? ref.invalidate(myClassroomProvider)
                    : ref.invalidate(classroomProvider(classroomId!)),
              ),
            ],
            data: (r) => r == null
                ? const [
                    MessageView(
                      icon: LucideIcons.doorClosed,
                      title: 'Ви не завідуєте кабінетом',
                      message: 'Якщо це помилка, зверніться до адміністратора.',
                    ),
                  ]
                : _details(context, r),
          ),
        ),
      ),
    );
  }

  List<Widget> _details(BuildContext context, Classroom r) {
    final c = context.colors;
    final fields = <(String, String)>[
      ('Номер', r.number),
      ('Назва', r.name),
      if (r.kind != null) ('Тип', r.kind!.label),
      if (r.capacity != null) ('Місць', '${r.capacity}'),
      (
        'Завідувач',
        r.headName == null
            ? 'Не призначено'
            : [r.headName!, ?r.headPosition].join(', '),
      ),
    ];
    return [
      if (r.photoIds.isNotEmpty) ...[
        _Photos(ids: r.photoIds),
        const SizedBox(height: AppSpace.s4),
      ],
      Text(r.name, style: AppText.h2.copyWith(color: c.foreground)),
      const SizedBox(height: AppSpace.s4),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s4,
          children: [
            for (final (label, value) in fields)
              ProfileField(label: label, value: value),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.s6),
      const SectionHeader(title: 'Документи'),
      const SizedBox(height: AppSpace.s3),
      AppAlert(
        message: r.hasPassport
            ? 'Паспорт кабінету (PDF) доступний у вебкабінеті.'
            : 'Паспорт кабінету ще не завантажено.',
      ),
      if (mine) ...[
        const SizedBox(height: AppSpace.s3),
        Text(
          'Змінити фото й паспорт кабінету можна у вебкабінеті.',
          style: AppText.caption.copyWith(color: c.mutedForeground),
        ),
      ],
    ];
  }
}

/// Фото кабінету: горизонтальна стрічка з індикатором сторінок.
class _Photos extends StatefulWidget {
  const _Photos({required this.ids});

  final List<String> ids;

  @override
  State<_Photos> createState() => _PhotosState();
}

class _PhotosState extends State<_Photos> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      spacing: AppSpace.s2,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: ColoredBox(
              color: c.surfaceSubtle,
              child: PageView.builder(
                itemCount: widget.ids.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => Image.network(
                  Classroom.photoUrl(Env.apiUrl, widget.ids[i]),
                  fit: BoxFit.cover,
                  semanticLabel: 'Фото кабінету ${i + 1}',
                  loadingBuilder: (context, child, progress) =>
                      progress == null ? child : const LoadingView(),
                  errorBuilder: (context, _, _) => Center(
                    child: Icon(
                      LucideIcons.imageOff,
                      size: 32,
                      color: c.mutedForeground,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (widget.ids.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              for (var i = 0; i < widget.ids.length; i++)
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == _page ? c.primary : c.border,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
