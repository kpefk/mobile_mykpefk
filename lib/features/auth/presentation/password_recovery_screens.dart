import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/form_screen.dart';
import '../data/auth_repository.dart';
import 'validators.dart';

/// Запит листа для скидання пароля — Figma «Auth / Відновлення пароля».
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();
  String? _emailError;
  String? _formError;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    setState(() {
      _emailError = AuthValidators.email(email);
      _formError = null;
    });
    if (_emailError != null) return;

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).requestPasswordReset(email);
      if (mounted) context.pushReplacement(Routes.resetLinkSent, extra: email);
    } on ApiException catch (e) {
      if (mounted) setState(() => _formError = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormScreen(
      content: [
        const IconTile(icon: LucideIcons.lock),
        const ScreenHeading(
          title: 'Відновлення пароля',
          description: Text(
            'Введіть ваш email, щоб отримати інструкції по відновленню пароля',
          ),
        ),
        AppTextField(
          label: 'Email',
          required: true,
          controller: _email,
          hint: 'student@kpefk.com.ua',
          leadingIcon: LucideIcons.mail,
          errorText: _emailError,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.send,
          autofillHints: const [AutofillHints.email],
          onSubmitted: (_) => _submit(),
          enabled: !_loading,
        ),
        if (_formError != null)
          AppAlert(message: _formError!, tone: AppAlertTone.error),
        AppButton(
          label: 'Відновити пароль',
          loading: _loading,
          onPressed: _loading ? null : _submit,
        ),
      ],
      footer: [
        InlineLink(
          prefix: 'Згадали пароль?',
          link: 'Увійти',
          onTap: () => context.go(Routes.login),
        ),
      ],
    );
  }
}

/// Підтвердження надсилання листа — Figma «Auth / Лист надіслано».
class ResetLinkSentScreen extends StatelessWidget {
  const ResetLinkSentScreen({super.key, this.email});

  final String? email;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FormScreen(
      topPadding: 72,
      gap: AppSpace.s5,
      onBack: () => context.go(Routes.login),
      content: [
        const IconTile(icon: LucideIcons.mailCheck, large: true),
        ScreenHeading(
          title: 'Лист надіслано',
          description: Text.rich(
            TextSpan(
              text: 'Інструкції з відновлення пароля надіслано на ',
              children: [
                TextSpan(
                  text: email ?? 'вашу пошту',
                  style: TextStyle(
                    color: c.foreground,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
        Text(
          'Не знайшли листа? Перевірте папку «Спам».',
          style: AppText.caption.copyWith(color: c.mutedForeground),
        ),
      ],
      footer: [
        AppButton(
          label: 'Повернутися до входу',
          onPressed: () => context.go(Routes.login),
        ),
      ],
    );
  }
}

/// Встановлення нового пароля за посиланням із листа —
/// Figma «Auth / Новий пароль». Маршрут `/reset-password?token=…` збігається
/// з посиланням у листі, тож з App Links посилання відкриватиме цей екран.
class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({super.key, required this.token});

  final String? token;

  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _passwordError;
  String? _confirmError;
  String? _formError;
  bool _loading = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final token = widget.token;
    final password = _password.text;
    setState(() {
      _passwordError = AuthValidators.newPassword(password);
      _confirmError = _confirm.text != password ? 'Паролі не збігаються' : null;
      _formError = null;
    });
    if (_passwordError != null || _confirmError != null) return;
    if (token == null || token.isEmpty) {
      setState(
        () => _formError =
            'Посилання недійсне. Запросіть новий лист для відновлення пароля.',
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .setNewPassword(token: token, password: password);
      if (mounted) context.go(Routes.passwordChanged);
    } on ApiException catch (e) {
      if (mounted) setState(() => _formError = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FormScreen(
      onBack: () => context.go(Routes.login),
      content: [
        const IconTile(icon: LucideIcons.shieldCheck),
        const ScreenHeading(
          title: 'Скидання пароля',
          description: Text(
            'Придумайте новий пароль для вашого облікового запису',
          ),
        ),
        AutofillGroup(
          child: Column(
            spacing: AppSpace.s4,
            children: [
              AppTextField(
                label: 'Новий пароль',
                required: true,
                controller: _password,
                leadingIcon: LucideIcons.lock,
                obscurable: true,
                errorText: _passwordError,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                enabled: !_loading,
              ),
              AppTextField(
                label: 'Підтвердити пароль',
                required: true,
                controller: _confirm,
                leadingIcon: LucideIcons.lock,
                obscurable: true,
                errorText: _confirmError,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                onSubmitted: (_) => _submit(),
                enabled: !_loading,
              ),
            ],
          ),
        ),
        Text(
          'Мінімум 8 символів. Використайте великі й малі літери та цифри.',
          style: AppText.caption.copyWith(color: c.mutedForeground),
        ),
        if (_formError != null)
          AppAlert(message: _formError!, tone: AppAlertTone.error),
      ],
      footer: [
        AppButton(
          label: 'Скинути пароль',
          loading: _loading,
          onPressed: _loading ? null : _submit,
        ),
      ],
    );
  }
}

/// Успішна зміна пароля — Figma «Auth / Пароль змінено».
class PasswordChangedScreen extends StatelessWidget {
  const PasswordChangedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FormScreen(
      showBack: false,
      topPadding: 160,
      gap: AppSpace.s5,
      content: const [
        IconTile(icon: LucideIcons.check, large: true, success: true),
        ScreenHeading(
          title: 'Пароль змінено',
          description: Text('Тепер ви можете увійти з новим паролем'),
        ),
      ],
      footer: [
        AppButton(label: 'Увійти', onPressed: () => context.go(Routes.login)),
      ],
    );
  }
}
