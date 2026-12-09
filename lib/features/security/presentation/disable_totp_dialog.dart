import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/state_views.dart';
import '../data/security_repository.dart';
import '../domain/security_validators.dart';

/// Діалог вимкнення TOTP: бекенд вимагає поточний код автентифікатора.
/// Повертає `true`, якщо 2FA вимкнено.
Future<bool?> showDisableTotpDialog(BuildContext context) => showDialog<bool>(
  context: context,
  builder: (_) => const _DisableTotpDialog(),
);

class _DisableTotpDialog extends ConsumerStatefulWidget {
  const _DisableTotpDialog();

  @override
  ConsumerState<_DisableTotpDialog> createState() => _DisableTotpDialogState();
}

class _DisableTotpDialogState extends ConsumerState<_DisableTotpDialog> {
  final _code = TextEditingController();
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _code.text.trim();
    final error = SecurityValidators.totpCode(code);
    setState(() => _error = error);
    if (error != null) return;
    setState(() => _loading = true);
    try {
      await ref.read(securityRepositoryProvider).disableTotp(code);
      if (mounted) Navigator.pop(context, true);
    } on Object catch (e) {
      if (mounted) setState(() => _error = errorMessageOf(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Вимкнути 2FA?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s4,
        children: [
          const Text(
            'Введіть поточний код із застосунку-автентифікатора. Після цього '
            'для входу знадобиться лише пароль.',
          ),
          AppTextField(
            label: 'Код',
            controller: _code,
            hint: '000000',
            errorText: _error,
            enabled: !_loading,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            autofillHints: const [AutofillHints.oneTimeCode],
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.pop(context, false),
          child: const Text('Скасувати'),
        ),
        TextButton(
          onPressed: _loading ? null : _submit,
          child: const Text('Вимкнути'),
        ),
      ],
    );
  }
}
