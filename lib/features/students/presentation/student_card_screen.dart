import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/profile_field.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/application/session_controller.dart';
import '../../auth/domain/app_user.dart';
import '../application/students_providers.dart';
import '../domain/student_record.dart';

/// Картка студента (`/students/:id`) — лише перегляд даних зі списку
/// `GET /students` (без ПДн). Редагування — у вебі; акаунт без нього
/// адміністратор створює кнопкою «Створити акаунт».
class StudentCardScreen extends ConsumerWidget {
  const StudentCardScreen({super.key, required this.studentId});

  final String studentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final record = ref.watch(studentRecordProvider(studentId));
    final now = ref.watch(clockProvider)();
    final admin =
        ref.watch(sessionProvider.select((s) => s.value?.role)) ==
        UserRole.administrator;
    return Scaffold(
      appBar: TopBar(
        title: 'Студент',
        onBack: () => backOrGo(context, Routes.adminStudents),
      ),
      body: record.when(
        loading: () => const LoadingView(),
        error: (e, _) => Center(
          child: MessageView.error(
            e,
            onRetry: () => ref.invalidate(studentsProvider),
          ),
        ),
        data: (s) => s == null
            ? const Center(
                child: MessageView(
                  icon: LucideIcons.userX,
                  title: 'Студента не знайдено',
                ),
              )
            : _Body(
                student: s,
                now: now,
                // Акаунт студента створює адміністратор (POST /admin/users).
                canCreateAccount: admin && !s.hasAccount,
              ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.student,
    required this.now,
    this.canCreateAccount = false,
  });

  final StudentRecord student;
  final DateTime now;
  final bool canCreateAccount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = student;
    final status = s.statusAt(now);
    final date = DateFormat('dd.MM.yyyy');
    String? period;
    if (s.educationBegin != null || s.educationEnd != null) {
      period = [
        s.educationBegin == null ? '…' : date.format(s.educationBegin!),
        s.educationEnd == null ? '…' : date.format(s.educationEnd!),
      ].join(' – ');
    }
    final study = <(String, String)>[
      if (s.groupName != null) ('Група', s.groupName!),
      if (s.courseName != null) ('Курс', s.courseName!),
      if (s.speciality != null) ('Спеціальність', s.speciality!),
      if (s.studyProgram != null) ('Освітня програма', s.studyProgram!),
      if (s.educationLevel != null) ('Освітній рівень', s.educationLevel!),
      if (s.educationForm != null)
        (
          'Форма навчання',
          s.isDualForm ? '${s.educationForm!} (дуальна)' : s.educationForm!,
        ),
      if (s.fundingSource != null) ('Фінансування', s.fundingSource!),
      if (s.budgetTransfer != null)
        ('Переведення на бюджет', s.budgetTransfer!),
      if (s.faculty != null) ('Відділення', s.faculty!),
      if (period != null) ('Строк навчання', period),
    ];
    final state = <(String, String)>[
      ('Стан', status.label),
      if (s.expelReason != null) ('Відрахування', s.expelReason!),
      if (s.academicLeave != null) ('Академвідпустка', s.academicLeave!),
      ('Акаунт у системі', s.hasAccount ? 'Є' : 'Немає'),
    ];

    Widget card(List<(String, String)> fields) => AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s4,
        children: [
          for (final (label, value) in fields)
            ProfileField(label: label, value: value),
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.s2,
        AppSpace.screen,
        AppSpace.s6,
      ),
      children: [
        Row(
          spacing: AppSpace.s4,
          children: [
            AppAvatar(initials: AppAvatar.initialsOf(s.fullName), size: 56),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s1,
                children: [
                  Text(
                    s.fullName,
                    style: AppText.h2.copyWith(color: c.foreground),
                  ),
                  Text(
                    status.label,
                    style: AppText.body.copyWith(
                      color: status == StudentStatus.studying
                          ? c.success
                          : c.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s6),
        const SectionHeader(title: 'Навчання'),
        const SizedBox(height: AppSpace.s3),
        card(study),
        const SizedBox(height: AppSpace.s6),
        const SectionHeader(title: 'Стан і доступ'),
        const SizedBox(height: AppSpace.s3),
        card(state),
        const SizedBox(height: AppSpace.s4),
        Text(
          'Дані з ЄДЕБО. Змінити їх можна у вебкабінеті.',
          style: AppText.caption.copyWith(color: c.mutedForeground),
        ),
        if (canCreateAccount) ...[
          const SizedBox(height: AppSpace.s4),
          AppButton(
            label: 'Створити акаунт',
            variant: AppButtonVariant.outline,
            leading: const Icon(LucideIcons.userPlus, size: 20),
            onPressed: () => context.push(Routes.newUserForStudent(s.id)),
          ),
        ],
      ],
    );
  }
}
