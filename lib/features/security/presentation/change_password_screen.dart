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
import '../data/security_repository.dart';
import '../domain/security_validators.dart';

/// «Змінити пароль» (`/settings/security/password`) —
/// `PATCH /users/profile/change-password`. Після успіху — повідомлення й
/// повернення назад (сесія лишається активною; бекенд надсилає подію безпеки).
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  String? _currentError;
  String? _passwordError;
  String? _repeatError;
  String? _formError;
  bool _loading = false;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final current = _current.text;
    final password = _password.text;
    setState(() {
      _currentError = SecurityValidators.currentPassword(current);
      _passwordError = SecurityValidators.newPassword(
        password,
        current: current,
      );
      _repeatError = SecurityValidators.repeat(_repeat.text, password);
      _formError = null;
    });
    if (_currentError != null ||
        _passwordError != null ||
        _repeatError != null) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await ref
          .read(securityRepositoryProvider)
          .changePassword(currentPassword: current, password: password);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Пароль змінено')));
      backOrGo(context, Routes.securitySettings);
    } on Object catch (e) {
      if (mounted) setState(() => _formError = errorMessageOf(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FormScreen(
      onBack: () => backOrGo(context, Routes.securitySettings),
      content: [
        const IconTile(icon: LucideIcons.lock),
        const ScreenHeading(
          title: 'Змінити пароль',
          description: Text('Введіть поточний пароль і придумайте новий'),
        ),
        AutofillGroup(
          child: Column(
            spacing: AppSpace.s4,
            children: [
              AppTextField(
                label: 'Поточний пароль',
                required: true,
                controller: _current,
                leadingIcon: LucideIcons.lock,
                obscurable: true,
                errorText: _currentError,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.password],
                enabled: !_loading,
              ),
              AppTextField(
                label: 'Новий пароль',
                required: true,
                controller: _password,
                leadingIcon: LucideIcons.keyRound,
                obscurable: true,
                errorText: _passwordError,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                enabled: !_loading,
              ),
              AppTextField(
                label: 'Повторіть новий пароль',
                required: true,
                controller: _repeat,
                leadingIcon: LucideIcons.keyRound,
                obscurable: true,
                errorText: _repeatError,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                onSubmitted: (_) => _submit(),
                enabled: !_loading,
              ),
            ],
          ),
        ),
        Text(
          'Мінімум 8 символів. Радимо поєднувати великі й малі літери та цифри.',
          style: AppText.caption.copyWith(color: c.mutedForeground),
        ),
        if (_formError != null)
          AppAlert(message: _formError!, tone: AppAlertTone.error),
      ],
      footer: [
        AppButton(
          label: 'Зберегти пароль',
          loading: _loading,
          onPressed: _loading ? null : _submit,
        ),
      ],
    );
  }
}
