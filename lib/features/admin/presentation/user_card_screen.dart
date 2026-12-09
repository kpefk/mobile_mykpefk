import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/list_item_nav.dart';
import '../../../core/widgets/profile_field.dart';
import '../../../core/widgets/role_badge.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/application/session_controller.dart';
import '../../profile/presentation/profile_screen.dart' show roleBadgeOf;
import '../application/admin_providers.dart';
import '../domain/admin_models.dart';

/// «Admin / Картка користувача»: шапка, обліковий запис, дані профілю й дії
/// (скинути пароль, вимкнути 2FA, деактивувати/активувати) з підтвердженням.
class UserCardScreen extends ConsumerStatefulWidget {
  const UserCardScreen({super.key, required this.userId});

  final String userId;

  @override
  ConsumerState<UserCardScreen> createState() => _UserCardScreenState();
}

class _UserCardScreenState extends ConsumerState<UserCardScreen> {
  AdminAction? _running;

  Future<void> _run(AdminAction action, AdminUser u) async {
    final text = confirmTextOf(action, u);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(text.title),
        content: Text(text.body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Скасувати'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(text.confirm),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _running = action);
    String message;
    try {
      await ref.read(adminActionsProvider).run(action, u.id);
      message = text.success;
    } on Object catch (e) {
      message = 'Не вдалося: ${errorMessageOf(e)}';
    }
    if (!mounted) return;
    setState(() => _running = null);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(adminUserProvider(widget.userId));
    return Scaffold(
      appBar: TopBar(
        title: 'Користувач',
        onBack: () => backOrGo(context, Routes.users),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(adminUserProvider(widget.userId).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.s2,
            AppSpace.screen,
            AppSpace.s6,
          ),
          children: user.when(
            skipLoadingOnRefresh: true,
            loading: () => const [LoadingView()],
            error: (e, _) => [
              MessageView.error(
                e,
                onRetry: () => ref.invalidate(adminUserProvider(widget.userId)),
              ),
            ],
            data: (u) => _content(u),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(AdminUser u) {
    final c = context.colors;
    final (roleLabel, roleTone) = roleBadgeOf(u.role);
    final isSelf = ref.watch(currentUserIdProvider) == u.id;
    final date = DateFormat('dd.MM.yyyy');
    final profileFields = <(String, String)>[
      if (u.groupName != null) ('Навчальна група', u.groupName!),
      if (u.teacherName != null && u.studentName == null)
        ('ПІБ викладача', u.teacherName!),
      if (u.positionName != null) ('Посада', u.positionName!),
      if (u.specialties.isNotEmpty)
        ('Закріплені спеціальності', u.specialties.join('\n')),
    ];

    Widget action(
      AdminAction a,
      IconData icon,
      String label, {
      bool destructive = false,
    }) {
      if (_running == a) {
        return const LoadingView(padding: EdgeInsets.all(AppSpace.s3));
      }
      return NavListItem(
        icon: icon,
        label: label,
        tone: destructive
            ? NavListItemTone.destructive
            : NavListItemTone.normal,
        chevron: !destructive,
        onTap: _running == null ? () => _run(a, u) : null,
      );
    }

    return [
      Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s4,
          vertical: AppSpace.s5,
        ),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: c.border),
        ),
        child: Column(
          spacing: 10,
          children: [
            AppAvatar(initials: AppAvatar.initialsOf(u.displayName), size: 72),
            Text(
              u.displayName,
              textAlign: TextAlign.center,
              style: AppText.h2.copyWith(color: c.foreground),
            ),
            Text(
              u.email,
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: c.mutedForeground),
            ),
            // Wrap: довга роль («Завідувач відділення») не вміщується в рядок.
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s1,
              children: [
                RoleBadge(label: roleLabel, tone: roleTone),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: u.isActive ? c.success : c.destructive,
                    shape: BoxShape.circle,
                  ),
                ),
                Text(
                  u.isActive ? 'Активний' : 'Деактивований',
                  style: AppText.caption.copyWith(
                    color: u.isActive ? c.success : c.destructive,
                  ),
                ),
              ],
            ),
            if (u.isFirstLogin)
              Text(
                'Ще не входив після створення або скидання пароля',
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(color: c.mutedForeground),
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.s6),
      const SectionHeader(title: 'Обліковий запис'),
      const SizedBox(height: AppSpace.s3),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s3,
          children: [
            ProfileField(label: 'Роль', value: roleLabel),
            ProfileField(
              label: 'Двофакторна автентифікація',
              value: u.twoFactorLabel,
            ),
            if (u.createdAt != null)
              ProfileField(label: 'Створено', value: date.format(u.createdAt!)),
          ],
        ),
      ),
      if (profileFields.isNotEmpty) ...[
        const SizedBox(height: AppSpace.s6),
        const SectionHeader(
          title: 'Дані профілю',
          description: 'Студент або викладач, пов\'язаний з акаунтом',
        ),
        const SizedBox(height: AppSpace.s3),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s3,
            children: [
              for (final (l, v) in profileFields)
                ProfileField(label: l, value: v),
            ],
          ),
        ),
      ],
      const SizedBox(height: AppSpace.s6),
      const SectionHeader(title: 'Дії'),
      const SizedBox(height: AppSpace.s3),
      AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s4,
          vertical: AppSpace.s1,
        ),
        child: Column(
          children: [
            NavListItem(
              icon: LucideIcons.userPen,
              label: 'Редагувати',
              onTap: _running == null
                  ? () => context.push(Routes.editUser(u.id))
                  : null,
            ),
            action(
              AdminAction.resetPassword,
              LucideIcons.mail,
              'Скинути пароль',
            ),
            if (u.twoFactorOn)
              action(
                AdminAction.resetTwoFactor,
                LucideIcons.shieldCheck,
                'Вимкнути 2FA',
              ),
          ],
        ),
      ),
      if (!isSelf) ...[
        const SizedBox(height: AppSpace.s3),
        u.isActive
            ? action(
                AdminAction.deactivate,
                LucideIcons.triangleAlert,
                'Деактивувати акаунт',
                destructive: true,
              )
            : action(
                AdminAction.activate,
                LucideIcons.userCheck,
                'Активувати акаунт',
              ),
      ],
    ];
  }
}

/// Тексти підтвердження й результату дії — що саме зробить бекенд.
class ConfirmText {
  const ConfirmText(this.title, this.body, this.confirm, this.success);

  final String title;
  final String body;
  final String confirm;
  final String success;
}

ConfirmText confirmTextOf(AdminAction action, AdminUser u) {
  final name = u.displayName;
  return switch (action) {
    AdminAction.resetPassword => ConfirmText(
      'Скинути пароль?',
      'Сервер згенерує новий тимчасовий пароль для «$name» і надішле його '
          'листом на ${u.email}. Поточний пароль одразу перестане діяти, '
          'акаунт знову позначиться як «ще не входив». Пароль у застосунку не '
          'показується. Уже відкриті сесії користувача не завершуються.',
      'Скинути пароль',
      'Тимчасовий пароль надіслано на ${u.email}',
    ),
    AdminAction.resetTwoFactor => ConfirmText(
      'Вимкнути 2FA?',
      'Двофакторну автентифікацію для «$name» буде вимкнено, а прив\'язку '
          'застосунку-автентифікатора видалено. Далі користувач входитиме лише '
          'з паролем, доки не увімкне 2FA знову. На сервері з модулем '
          'сповіщень він отримає сповіщення безпеки.',
      'Вимкнути 2FA',
      '2FA для «$name» вимкнено',
    ),
    AdminAction.deactivate => ConfirmText(
      'Деактивувати акаунт?',
      '«$name» більше не зможе увійти (${u.email}). Дані не видаляються, '
          'акаунт можна знову активувати. Після оновлення сервера вже відкриті '
          'сесії користувача також завершаться під час наступного запиту; '
          'до оновлення вони діють до закінчення строку.',
      'Деактивувати',
      'Акаунт «$name» деактивовано',
    ),
    AdminAction.activate => ConfirmText(
      'Активувати акаунт?',
      '«$name» знову зможе входити з поточним паролем (${u.email}).',
      'Активувати',
      'Акаунт «$name» активовано',
    ),
  };
}
