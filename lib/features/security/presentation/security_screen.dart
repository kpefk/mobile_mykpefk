import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/list_item_nav.dart';
import '../../../core/widgets/profile_field.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../profile/application/profile_providers.dart';
import '../application/security_providers.dart';
import '../data/security_repository.dart';
import '../domain/two_factor.dart';
import 'disable_totp_dialog.dart';

/// «Безпека» (`/settings/security`, також push-сповіщення безпеки):
/// стан 2FA з увімкненням/вимкненням, зміна пароля й email, Google-акаунт.
/// Окремого макета немає — зібрано з компонентів профілю.
class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  bool _busy = false;

  void _refreshStatus() {
    ref.invalidate(twoFactorStatusProvider);
    ref.invalidate(profileProvider);
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _enableEmail(TwoFactorStatus s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Увімкнути код на email?'),
        content: Text(
          'Під час кожного входу на ${s.maskedEmail} надходитиме '
          'одноразовий код. Вимкнути цей спосіб зможе адміністратор.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Скасувати'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Увімкнути'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(securityRepositoryProvider).enableEmail();
      _snack('Двофакторну автентифікацію через email увімкнено');
    } on Object catch (e) {
      _snack('Не вдалося: ${errorMessageOf(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
      _refreshStatus();
    }
  }

  Future<void> _disableTotp() async {
    final done = await showDisableTotpDialog(context);
    if (done != true || !mounted) return;
    _snack('Двофакторну автентифікацію вимкнено');
    _refreshStatus();
  }

  Future<void> _setupTotp() async {
    final done = await context.push<bool>(Routes.totpSetup);
    if (done == true && mounted) {
      _snack('Автентифікатор підключено');
      _refreshStatus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final status = ref.watch(twoFactorStatusProvider);

    return Scaffold(
      appBar: TopBar(
        title: 'Безпека',
        onBack: () => backOrGo(context, Routes.profile),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(twoFactorStatusProvider.future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.s2,
            AppSpace.screen,
            AppSpace.s6,
          ),
          children: [
            const SectionHeader(
              title: 'Двофакторна автентифікація',
              description: 'Додатковий код під час входу',
            ),
            const SizedBox(height: AppSpace.s3),
            status.when(
              skipLoadingOnRefresh: true,
              loading: () => const LoadingView(),
              error: (e, _) => MessageView.error(
                e,
                onRetry: () => ref.invalidate(twoFactorStatusProvider),
              ),
              data: (s) => _TwoFactorCard(
                status: s,
                busy: _busy,
                onSetupTotp: _setupTotp,
                onEnableEmail: () => _enableEmail(s),
                onDisableTotp: _disableTotp,
              ),
            ),
            const SizedBox(height: AppSpace.s6),
            const SectionHeader(title: 'Обліковий запис'),
            const SizedBox(height: AppSpace.s3),
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s4,
                vertical: AppSpace.s1,
              ),
              child: Column(
                children: [
                  NavListItem(
                    icon: LucideIcons.lock,
                    label: 'Змінити пароль',
                    onTap: () => context.push(Routes.changePassword),
                  ),
                  NavListItem(
                    icon: LucideIcons.mail,
                    label: 'Змінити email',
                    onTap: () => context.push(Routes.changeEmail),
                  ),
                  NavListItem(
                    iconWidget: SvgPicture.asset(
                      'assets/brand/google-g.svg',
                      width: 16,
                      height: 16,
                      colorFilter: ColorFilter.mode(
                        c.foreground,
                        BlendMode.srcIn,
                      ),
                    ),
                    label: 'Google-акаунт',
                    onTap: () => showGoogleAccountInfo(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Пояснення про Google-акаунт: окремого прив'язування бекенд не має
/// (`/auth/oauth/connect/google` — лише вхід через редірект у вебі).
void showGoogleAccountInfo(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Google-акаунт'),
      content: const Text(
        'Окремо прив\'язувати Google-акаунт не потрібно: кнопка «Увійти '
        'через Google» на екрані входу працює, якщо адреса Google збігається '
        'з email вашого облікового запису.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Зрозуміло'),
        ),
      ],
    ),
  );
}

class _TwoFactorCard extends StatelessWidget {
  const _TwoFactorCard({
    required this.status,
    required this.busy,
    required this.onSetupTotp,
    required this.onEnableEmail,
    required this.onDisableTotp,
  });

  final TwoFactorStatus status;
  final bool busy;
  final VoidCallback onSetupTotp;
  final VoidCallback onEnableEmail;
  final VoidCallback onDisableTotp;

  @override
  Widget build(BuildContext context) {
    final s = status;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s4,
        children: [
          Row(
            spacing: AppSpace.s4,
            children: [
              Expanded(
                child: ProfileField(label: 'Спосіб', value: s.method.label),
              ),
              if (s.maskedEmail.isNotEmpty)
                Expanded(
                  child: ProfileField(label: 'Email', value: s.maskedEmail),
                ),
            ],
          ),
          ...switch (s.method) {
            TwoFactorMethod.none => [
              const AppAlert(
                message:
                    'Увімкніть 2FA, щоб ніхто не зміг увійти лише з '
                    'вашим паролем.',
              ),
              AppButton(
                label: 'Підключити автентифікатор',
                leading: const Icon(LucideIcons.smartphone, size: 20),
                onPressed: busy ? null : onSetupTotp,
              ),
              AppButton(
                label: 'Отримувати код на email',
                variant: AppButtonVariant.outline,
                leading: const Icon(LucideIcons.mail, size: 20),
                loading: busy,
                onPressed: busy ? null : onEnableEmail,
              ),
            ],
            TwoFactorMethod.totp => [
              const AppAlert(
                tone: AppAlertTone.success,
                message:
                    'Під час входу вводьте код із застосунку-'
                    'автентифікатора.',
              ),
              AppButton(
                label: 'Вимкнути 2FA',
                variant: AppButtonVariant.outline,
                onPressed: busy ? null : onDisableTotp,
              ),
            ],
            TwoFactorMethod.email => [
              AppAlert(
                tone: AppAlertTone.success,
                message:
                    'Код для входу надходить на ${s.maskedEmail}. '
                    'Щоб вимкнути цей спосіб, зверніться до адміністратора.',
              ),
              AppButton(
                label: 'Перейти на автентифікатор',
                variant: AppButtonVariant.outline,
                leading: const Icon(LucideIcons.smartphone, size: 20),
                onPressed: busy ? null : onSetupTotp,
              ),
            ],
          },
        ],
      ),
    );
  }
}
