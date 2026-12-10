import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/brand_lockup.dart';
import '../../../core/widgets/form_screen.dart';
import '../application/session_controller.dart';
import '../data/auth_repository.dart';
import '../data/google_auth_service.dart';
import 'validators.dart';

/// Вхід — Figma «Auth / Вхід».
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  String? _emailError;
  String? _passwordError;
  String? _formError;
  bool _loading = false;
  bool _googleLoading = false;

  bool get _busy => _loading || _googleLoading;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    setState(() {
      _emailError = AuthValidators.email(email);
      _passwordError = AuthValidators.loginPassword(password);
      _formError = null;
    });
    if (_emailError != null || _passwordError != null) return;

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      final result = await ref
          .read(sessionProvider.notifier)
          .login(email: email, password: password);
      if (!mounted) return;
      if (result is TwoFactorRequired) {
        ref
            .read(pendingLoginProvider.notifier)
            .set(
              PendingLogin(
                email: email,
                password: password,
                method: result.method,
              ),
            );
        context.push(Routes.twoFactor);
      }
      // LoginSuccess: маршрутизатор сам переведе на головну.
    } on ApiException catch (e) {
      if (mounted) setState(() => _formError = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _googleLoading = true;
      _formError = null;
    });
    try {
      final result = await ref.read(sessionProvider.notifier).loginWithGoogle();
      // Акаунт з 2FA: незавершений вхід уже збережено — далі код.
      if (result is TwoFactorRequired && mounted) {
        context.push(Routes.twoFactor);
      }
    } on GoogleSignInCancelled {
      // Користувач передумав — нічого не показуємо.
    } on ApiException catch (e) {
      if (mounted) setState(() => _formError = e.message);
    } on StateError catch (e) {
      if (mounted) setState(() => _formError = e.message);
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FormScreen(
      showBack: false,
      topPadding: AppSpace.s8,
      content: [
        const Align(alignment: Alignment.centerLeft, child: BrandLockup()),
        const SizedBox(height: AppSpace.s2),
        const ScreenHeading(
          title: 'Вхід в систему',
          description: Text('Введіть ваш email нижче, щоб увійти в систему'),
        ),
        AutofillGroup(
          child: Column(
            spacing: AppSpace.s4,
            children: [
              AppTextField(
                label: 'Email',
                required: true,
                controller: _email,
                hint: 'my@kpefk.com.ua',
                leadingIcon: LucideIcons.mail,
                errorText: _emailError,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                enabled: !_busy,
              ),
              AppTextField(
                label: 'Пароль',
                required: true,
                controller: _password,
                hint: 'Введіть пароль',
                leadingIcon: LucideIcons.lock,
                obscurable: true,
                errorText: _passwordError,
                linkLabel: 'Забули пароль?',
                onLinkTap: () => context.push(Routes.forgotPassword),
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onSubmitted: (_) => _submit(),
                enabled: !_busy,
              ),
            ],
          ),
        ),
        if (_formError != null)
          AppAlert(message: _formError!, tone: AppAlertTone.error),
        AppButton(
          label: 'Увійти',
          loading: _loading,
          onPressed: _busy ? null : _submit,
        ),
        const TextDivider('або продовжити з'),
        AppButton(
          label: 'Увійти через Google',
          variant: AppButtonVariant.outline,
          loading: _googleLoading,
          leading: SvgPicture.asset(
            'assets/brand/google-g.svg',
            width: 20,
            height: 20,
          ),
          onPressed: _busy ? null : _signInWithGoogle,
        ),
      ],
      footer: [
        InlineLink(
          prefix: 'Не маєте облікового запису?',
          link: 'Зареєструватися',
          onTap: () => context.push(Routes.register),
        ),
        Text(
          '© ${DateTime.now().year} ВСП КПЕФК ЛНТУ',
          textAlign: TextAlign.center,
          style: AppText.caption.copyWith(color: c.mutedForeground),
        ),
      ],
    );
  }
}
