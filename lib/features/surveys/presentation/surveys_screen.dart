import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/plural.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/entity_row.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../application/surveys_providers.dart';
import '../domain/survey.dart';

/// «Опитування» студента (`/surveys`, також push `SURVEY_NEW`): відкриті
/// опитування групи — спершу непройдені, потім пройдені.
class SurveysScreen extends ConsumerWidget {
  const SurveysScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final surveys = ref.watch(mySurveysProvider);
    return Scaffold(
      appBar: TopBar(title: 'Опитування', onBack: () => backOrHome(context)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(mySurveysProvider.future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.s2,
            AppSpace.screen,
            AppSpace.s6,
          ),
          children: surveys.when(
            skipLoadingOnRefresh: true,
            loading: () => const [LoadingView()],
            error: (e, _) => [
              MessageView.error(
                e,
                onRetry: () => ref.invalidate(mySurveysProvider),
              ),
            ],
            data: (all) {
              if (all.isEmpty) {
                return const [
                  MessageView(
                    icon: LucideIcons.messageSquareText,
                    title: 'Опитувань немає',
                    message: 'Коли для вашої групи відкриють опитування, воно '
                        'з\'явиться тут.',
                  ),
                ];
              }
              final pending = [for (final s in all) if (!s.completed) s];
              final done = [for (final s in all) if (s.completed) s];
              return [
                SectionHeader(
                  title: 'Потрібно пройти',
                  description: pending.isEmpty
                      ? null
                      : pluralCount(pending.length, 'опитування', 'опитування', 'опитувань'),
                ),
                const SizedBox(height: AppSpace.s3),
                pending.isEmpty
                    ? const AppCard(
                        child: Text('Ви пройшли всі відкриті опитування. Дякуємо!'),
                      )
                    : _list(context, pending),
                if (done.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s6),
                  const SectionHeader(title: 'Пройдені'),
                  const SizedBox(height: AppSpace.s3),
                  _list(context, done),
                ],
              ];
            },
          ),
        ),
      ),
    );
  }

  Widget _list(BuildContext context, List<Survey> items) => AppCard(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpace.s4,
      vertical: AppSpace.s1,
    ),
    child: Column(
      children: [
        for (var i = 0; i < items.length; i++)
          EntityRow(
            title: items[i].title,
            icon: items[i].completed
                ? LucideIcons.circleCheck
                : LucideIcons.messageSquareText,
            subtitle: surveyMeta(items[i]),
            muted: items[i].completed,
            divider: i < items.length - 1,
            onTap: () => context.push(Routes.survey(items[i].id)),
          ),
      ],
    ),
  );

  /// `Пройдено` або `5 питань · до 12 груд. · анонімне`.
  static String surveyMeta(Survey s) {
    if (s.completed) return 'Пройдено';
    return [
      pluralCount(s.questions.length, 'питання', 'питання', 'питань'),
      if (s.closesAt != null) 'до ${DateFormat('d MMM', 'uk').format(s.closesAt!)}',
      if (s.isAnonymous) 'анонімне',
    ].join(' · ');
  }
}
