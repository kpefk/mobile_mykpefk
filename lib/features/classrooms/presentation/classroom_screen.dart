import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/config/env.dart';
import '../../../core/utils/link_opener.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/profile_field.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../application/classrooms_providers.dart';
import '../domain/classroom.dart';
import 'classroom_photo.dart';

/// Картка кабінету (`/classrooms/:id`) або «Мій кабінет» викладача-
/// завідувача (`/classrooms/my`, [mine]). Фото — галерея з повноекранним
/// переглядом (байти з публічного проксі бекенду, кеш за `fileId`);
/// паспорт (PDF) відкривається за посиланням у браузері чи переглядачі PDF
/// ([ClassroomPassportButton]); редагування — у вебкабінеті.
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
        ClassroomGallery(ids: r.photoIds, title: r.title),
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
      if (r.hasPassport)
        ClassroomPassportButton(classroom: r)
      else
        const AppAlert(message: 'Паспорт кабінету ще не завантажено.'),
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

/// «Відкрити паспорт (PDF)»: посилання з бекенду відкривається поза
/// застосунком (браузер або переглядач PDF телефона).
class ClassroomPassportButton extends ConsumerWidget {
  const ClassroomPassportButton({
    super.key,
    required this.classroom,
    this.apiUrl = Env.apiUrl,
  });

  final Classroom classroom;

  /// Базова адреса бекенду для проксі паспорта (у тестах — підмінна).
  final String apiUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppButton(
      label: 'Відкрити паспорт (PDF)',
      variant: AppButtonVariant.outline,
      leading: const Icon(LucideIcons.fileText),
      onPressed: () async {
        final uri = classroom.passportUri(apiUrl);
        var opened = false;
        if (uri != null) {
          try {
            opened = await ref.read(linkOpenerProvider)(uri);
          } on Object {
            opened = false;
          }
        }
        if (!opened && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Не вдалося відкрити паспорт. Перевірте, чи є на телефоні '
                'браузер або переглядач PDF.',
              ),
            ),
          );
        }
      },
    );
  }
}
