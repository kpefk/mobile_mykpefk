import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/plural.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/progress_row.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../grades/application/journal_providers.dart';
import '../domain/attendance_summary.dart';

/// Відвідуваність поточного семестру по всіх дисциплінах (перехід
/// «Детальніше» з головної та маршрут push-сповіщення `/attendance`).
/// Окремого макета немає — зібрано з компонентів ряду 02.
class AttendanceScreen extends ConsumerWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final term = ref.watch(currentTermProvider);
    final journal = ref.watch(myJournalProvider);

    return Scaffold(
      appBar: TopBar(
        title: 'Відвідуваність',
        subtitle: '$term семестр',
        onBack: () => backOrHome(context),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(myJournalProvider.future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.s2,
            AppSpace.screen,
            AppSpace.s6,
          ),
          children: journal.when(
            skipLoadingOnRefresh: true,
            loading: () => const [LoadingView()],
            error: (e, _) => [
              MessageView.error(
                e,
                onRetry: () => ref.invalidate(myJournalProvider),
              ),
            ],
            data: (j) {
              final summary = AttendanceSummary.of(j.forTerm(term));
              if (summary.disciplines.isEmpty) {
                return const [
                  MessageView(
                    icon: LucideIcons.userCheck,
                    title: 'Відміток поки немає',
                    message:
                        'Відвідуваність з\'явиться після перших занять '
                        'у журналі.',
                  ),
                ];
              }
              return [
                StatCardRow(
                  left: StatCard(
                    label: 'Відвідуваність',
                    value: '${summary.percent}%',
                    hint: 'Поріг — ${AttendanceSummary.riskThreshold}%',
                    tone: summary.atRisk
                        ? StatCardTone.warning
                        : StatCardTone.normal,
                  ),
                  right: StatCard(
                    label: 'Пропусків',
                    value: '${summary.missed}',
                    hint: 'Разом із поважними причинами',
                  ),
                ),
                const SizedBox(height: AppSpace.s6),
                SectionHeader(
                  title: 'За дисциплінами',
                  description: pluralCount(
                    summary.disciplines.length,
                    'дисципліна',
                    'дисципліни',
                    'дисциплін',
                  ),
                ),
                const SizedBox(height: AppSpace.s3),
                AppCard(
                  child: Column(
                    spacing: AppSpace.s4,
                    children: [
                      for (final d in summary.disciplines)
                        ProgressRow(
                          label: d.subjectName,
                          percent: d.percent,
                          warning: d.atRisk,
                        ),
                    ],
                  ),
                ),
              ];
            },
          ),
        ),
      ),
    );
  }
}
