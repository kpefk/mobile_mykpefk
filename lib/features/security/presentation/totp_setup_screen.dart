import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/otp_input.dart';
import '../../../core/widgets/state_views.dart';
import '../data/security_repository.dart';
import '../domain/security_validators.dart';
import '../domain/two_factor.dart';

/// Підключення застосунку-автентифікатора (`/settings/security/totp`):
/// `POST /auth/2fa/totp/setup` → QR і секрет (можна скопіювати) → код →
/// `POST /auth/2fa/totp/verify-setup`. Повертає `true` через `pop`.
class TotpSetupScreen extends ConsumerStatefulWidget {
  const TotpSetupScreen({super.key});

  @override
  ConsumerState<TotpSetupScreen> createState() => _TotpSetupScreenState();
}

class _TotpSetupScreenState extends ConsumerState<TotpSetupScreen> {
  final _code = TextEditingController();
  late Future<TotpSetup> _setup = _start();
  String? _error;
  bool _loading = false;

  Future<TotpSetup> _start() =>
      ref.read(securityRepositoryProvider).startTotp();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _copy(String text, String what) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$what скопійовано')));
  }

  Future<void> _confirm() async {
    final code = _code.text.trim();
    final error = SecurityValidators.totpCode(code);
    setState(() => _error = error);
    if (error != null) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await ref.read(securityRepositoryProvider).confirmTotp(code);
      if (mounted) context.pop(true);
    } on Object catch (e) {
      if (mounted) setState(() => _error = errorMessageOf(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    void back() => backOrGo(context, Routes.securitySettings);
    return FutureBuilder<TotpSetup>(
      future: _setup,
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(
            appBar: TopBar(title: 'Автентифікатор', onBack: back),
            body: Center(
              child: MessageView.error(
                snap.error!,
                onRetry: () => setState(() => _setup = _start()),
              ),
            ),
          );
        }
        final setup = snap.data;
        if (setup == null) {
          return Scaffold(
            appBar: TopBar(title: 'Автентифікатор', onBack: back),
            body: const LoadingView(),
          );
        }
        return FormScreen(
          onBack: back,
          content: [
            const ScreenHeading(
              title: 'Підключіть автентифікатор',
              description: Text(
                'Відскануйте QR-код у Google Authenticator, Microsoft '
                'Authenticator чи іншому застосунку або введіть ключ вручну.',
              ),
            ),
            _SecretCard(setup: setup, onCopy: _copy),
            const ScreenHeading(
              title: 'Введіть код',
              description: Text('6 цифр, які показує застосунок'),
            ),
            OtpInput(
              controller: _code,
              autofocus: false,
              hasError: _error != null,
              enabled: !_loading,
              onCompleted: (_) => _confirm(),
            ),
            if (_error != null)
              AppAlert(message: _error!, tone: AppAlertTone.error),
          ],
          footer: [
            AppButton(
              label: 'Підтвердити',
              loading: _loading,
              onPressed: _loading ? null : _confirm,
            ),
          ],
        );
      },
    );
  }
}

class _SecretCard extends StatelessWidget {
  const _SecretCard({required this.setup, required this.onCopy});

  final TotpSetup setup;
  final void Function(String text, String what) onCopy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final qr = setup.qrPng;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s4,
        children: [
          if (qr != null)
            Center(
              child: Container(
                // QR читається лише на світлому тлі — і в темній темі.
                padding: const EdgeInsets.all(AppSpace.s2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Image.memory(
                  qr,
                  width: 184,
                  height: 184,
                  filterQuality: FilterQuality.none,
                  semanticLabel: 'QR-код для автентифікатора',
                ),
              ),
            ),
          Text(
            'Ключ',
            style: AppText.caption.copyWith(color: c.mutedForeground),
          ),
          SelectableText(
            setup.groupedSecret,
            style: AppText.monoValue.copyWith(color: c.foreground),
          ),
          Row(
            spacing: AppSpace.s3,
            children: [
              Expanded(
                child: AppButton(
                  label: 'Копіювати ключ',
                  variant: AppButtonVariant.secondary,
                  leading: const Icon(LucideIcons.copy, size: 20),
                  onPressed: () => onCopy(setup.secret, 'Ключ'),
                ),
              ),
              if (setup.otpauthUrl.isNotEmpty)
                Expanded(
                  child: AppButton(
                    label: 'Посилання',
                    variant: AppButtonVariant.outline,
                    leading: const Icon(LucideIcons.link, size: 20),
                    onPressed: () =>
                        onCopy(setup.otpauthUrl, 'Посилання otpauth'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
