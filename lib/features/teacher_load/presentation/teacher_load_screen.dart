import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/academic_calendar.dart';
import '../../../core/utils/current_term.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/list_item_grade.dart';
import '../../../core/widgets/profile_field.dart';
import '../../../core/widgets/progress_row.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../core/widgets/state_views.dart';
import '../application/teacher_load_providers.dart';
import '../domain/teacher_load.dart';

/// «Навантаження» викладача (`/teacher-load`) — перегляд
/// `GET /teacher-load/my` на поточний навчальний рік: години проти ліміту
/// (720 × ставка), дисципліни за робочими планами, керівництво дипломами.
/// Розподіл і затвердження — у вебкабінеті.
class TeacherLoadScreen extends ConsumerWidget {
  const TeacherLoadScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final load = ref.watch(teacherLoadProvider);
    final (year, _) = ref.watch(academicNowProvider);
    return Scaffold(
      appBar: TopBar(
        title: 'Навантаження',
        subtitle: '${AcademicCalendar.displayYear(year)} н. р.',
        onBack: () => backOrHome(context),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(teacherLoadProvider.future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.s2,
            AppSpace.screen,
            AppSpace.s6,
          ),
          children: load.when(
            skipLoadingOnRefresh: true,
            loading: () => const [LoadingView()],
            error: (e, _) => [
              MessageView.error(
                e,
                onRetry: () => ref.invalidate(teacherLoadProvider),
              ),
            ],
            data: (l) => !l.hasTeacher
                ? const [
                    MessageView(
                      icon: LucideIcons.userX,
                      title: 'Немає профілю викладача',
                      message: 'Навантаження рахується для викладачів із '
                          'кадрових даних ЄДЕБО.',
                    ),
                  ]
                : _content(l),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(TeacherLoad l) {
    final percent = l.percentOfLimit;
    return [
      StatCardRow(
        left: StatCard(
          label: 'Навчальних годин',
          value: formatHours(l.totalTeachingHours),
          hint: 'ліміт ${formatHours(l.teachingHoursLimit)}',
          tone: l.exceeded ? StatCardTone.warning : StatCardTone.normal,
        ),
        right: StatCard(
          label: 'Дисциплін',
          value: '${l.disciplineCount}',
          hint: l.disciplineCount > 5 ? 'понад рекомендовані 5' : 'до 5 рекомендовано',
          tone: l.disciplineCount > 5 ? StatCardTone.warning : StatCardTone.normal,
        ),
      ),
      const SizedBox(height: AppSpace.s3),
      AppCard(
        child: ProgressRow(
          label: 'Заповнення ліміту',
          percent: percent > 100 ? 100 : percent,
          valueLabel: '$percent%',
          warning: l.exceeded,
        ),
      ),
      if (l.exceeded) ...[
        const SizedBox(height: AppSpace.s3),
        const AppAlert(
          tone: AppAlertTone.error,
          message: 'Навантаження перевищує ліміт 720 год × ставка.',
        ),
      ],
      if (l.hasDiploma) ...[
        const SizedBox(height: AppSpace.s6),
        const SectionHeader(title: 'Дипломні роботи'),
        const SizedBox(height: AppSpace.s3),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s4,
            children: [
              if (l.diplomaQuota != null)
                ProfileField(label: 'Квота керівництва', value: '${l.diplomaQuota}'),
              ProfileField(
                label: 'Керівництво, год',
                value: 'план ${formatHours(l.diplomaHoursPlanned)} · '
                    'факт ${formatHours(l.diplomaHoursActual)}',
              ),
              if (l.diplomaReviewHours > 0)
                ProfileField(
                  label: 'Рецензування, год',
                  value: formatHours(l.diplomaReviewHours),
                ),
            ],
          ),
        ),
      ],
      if (l.plans.isEmpty) ...[
        const SizedBox(height: AppSpace.s6),
        const MessageView(
          icon: LucideIcons.bookOpen,
          title: 'Дисциплін не призначено',
          message: 'На цей навчальний рік навантаження ще не розподілене.',
        ),
      ],
      for (final p in l.plans) ...[
        const SizedBox(height: AppSpace.s6),
        SectionHeader(
          title: p.label,
          description: '${formatHours(p.totalTeachingHours)} год',
        ),
        const SizedBox(height: AppSpace.s3),
        AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s4,
            vertical: AppSpace.s1,
          ),
          child: Column(
            children: [
              for (var i = 0; i < p.components.length; i++)
                GradeListItem(
                  title: p.components[i].name,
                  meta: componentMeta(p.components[i]),
                  value: formatHours(p.components[i].subtotal),
                  divider: i < p.components.length - 1,
                ),
            ],
          ),
        ),
      ],
    ];
  }

  /// `3 семестр · 2 групи · Лек. 30 · Практ./лаб. 40 · Інше 4`.
  static String componentMeta(LoadComponent c) {
    String h(String label, double v) => '$label ${formatHours(v)}';
    return [
      if (c.semesterNumber > 0) '${c.semesterNumber} семестр',
      if (c.groupCount > 0) 'груп: ${c.groupCount}',
      if (c.lecture > 0) h('Лек.', c.lecture),
      if (c.practicalLab > 0) h('Практ./лаб.', c.practicalLab),
      if (c.seminar > 0) h('Сем.', c.seminar),
      if (c.independent > 0) h('СПРС', c.independent),
      if (c.examPrep > 0) h('Конс.', c.examPrep),
      if (c.other > 0) h('Інше', c.other),
    ].join(' · ');
  }
}
