import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/application/session_controller.dart';
import '../data/security_repository.dart';
import '../domain/security_validators.dart';

/// «Змінити email» (`/settings/security/email`) — `POST /users/profile/email`.
/// Адреса змінюється лише після переходу за посиланням із листа на нову
/// пошту (посилання відкриває вебкабінет), тож після запиту показуємо
/// екран «Перевірте пошту».
class ChangeEmailScreen extends ConsumerStatefulWidget {
  const ChangeEmailScreen({super.key});

  @override
  ConsumerState<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends ConsumerState<ChangeEmailScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _emailError;
  String? _passwordError;
  String? _formError;
  String? _sentTo;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final current = ref.read(sessionProvider).value?.email;
    final email = _email.text.trim();
    setState(() {
      _emailError = SecurityValidators.newEmail(email, current: current);
      _passwordError = SecurityValidators.currentPassword(_password.text);
      _formError = null;
    });
    if (_emailError != null || _passwordError != null) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await ref
          .read(securityRepositoryProvider)
          .requestEmailChange(newEmail: email, password: _password.text);
      if (mounted) setState(() => _sentTo = email);
    } on Object catch (e) {
      if (mounted) setState(() => _formError = errorMessageOf(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    void back() => backOrGo(context, Routes.securitySettings);
    final sent = _sentTo;
    if (sent != null) {
      return FormScreen(
        onBack: back,
        topPadding: 120,
        gap: AppSpace.s5,
        content: [
          const IconTile(
            icon: LucideIcons.mailCheck,
            large: true,
            success: true,
          ),
          ScreenHeading(
            title: 'Перевірте пошту',
            description: Text(
              'Ми надіслали лист на $sent. Перейдіть за посиланням у ньому — '
              'після цього email для входу зміниться.',
            ),
          ),
        ],
        footer: [AppButton(label: 'Готово', onPressed: back)],
      );
    }

    final current = ref.watch(sessionProvider).value?.email;
    return FormScreen(
      onBack: back,
      content: [
        const IconTile(icon: LucideIcons.mail),
        ScreenHeading(
          title: 'Змінити email',
          description: Text(
            current == null
                ? 'Вкажіть нову адресу та підтвердьте паролем'
                : 'Зараз: $current. Вкажіть нову адресу та підтвердьте паролем',
          ),
        ),
        AppTextField(
          label: 'Новий email',
          required: true,
          controller: _email,
          leadingIcon: LucideIcons.mail,
          hint: 'name@kpefk.com.ua',
          errorText: _emailError,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          enabled: !_loading,
        ),
        AppTextField(
          label: 'Поточний пароль',
          required: true,
          controller: _password,
          leadingIcon: LucideIcons.lock,
          obscurable: true,
          errorText: _passwordError,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          onSubmitted: (_) => _submit(),
          enabled: !_loading,
        ),
        if (_formError != null)
          AppAlert(message: _formError!, tone: AppAlertTone.error),
      ],
      footer: [
        AppButton(
          label: 'Надіслати лист',
          loading: _loading,
          onPressed: _loading ? null : _submit,
        ),
      ],
    );
  }
}
