import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/otp_input.dart';
import '../application/session_controller.dart';
import '../data/auth_repository.dart';

/// Другий крок входу — Figma «Auth / Вхід — код 2FA».
class TwoFactorScreen extends ConsumerStatefulWidget {
  const TwoFactorScreen({super.key});

  @override
  ConsumerState<TwoFactorScreen> createState() => _TwoFactorScreenState();
}

class _TwoFactorScreenState extends ConsumerState<TwoFactorScreen> {
  /// Бекенд дозволяє 5 спроб входу на хвилину — не даємо їх «спалити».
  static const _resendCooldown = Duration(seconds: 60);

  final _code = TextEditingController();
  String? _error;
  String? _info;
  bool _loading = false;
  bool _resending = false;
  int _cooldownLeft = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldownLeft = _resendCooldown.inSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_cooldownLeft <= 1) t.cancel();
      setState(() => _cooldownLeft--);
    });
  }

  Future<void> _verify(PendingLogin pending) async {
    final code = _code.text;
    if (code.length != 6) {
      setState(() => _error = 'Введіть 6-значний код');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(sessionProvider.notifier)
          .login(email: pending.email, password: pending.password, code: code);
      if (result is LoginSuccess) {
        ref.read(pendingLoginProvider.notifier).clear();
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
        _code.clear();
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Повторний вхід без коду — бекенд надсилає новий лист.
  Future<void> _resend(PendingLogin pending) async {
    setState(() {
      _resending = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .login(email: pending.email, password: pending.password);
      if (mounted) {
        setState(() => _info = 'Новий код надіслано на ${pending.email}.');
        _code.clear();
        _startCooldown();
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = ref.watch(pendingLoginProvider);
    if (pending == null) {
      // Сюди потрапили без першого кроку (напр. відновлення процесу ОС).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go(Routes.login);
      });
      return const Scaffold();
    }

    final isEmail = pending.method == TwoFactorMethod.email;
    final busy = _loading || _resending;
    final c = context.colors;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) ref.read(pendingLoginProvider.notifier).clear();
      },
      child: FormScreen(
        content: [
          const IconTile(icon: LucideIcons.shieldCheck),
          ScreenHeading(
            title: 'Підтвердження входу',
            description: Text(
              isEmail
                  ? 'Для вашого акаунта увімкнено двофакторну автентифікацію. '
                        'Введіть 6-значний код із листа.'
                  : 'Для вашого акаунта увімкнено двофакторну автентифікацію. '
                        'Введіть 6-значний код із застосунку-автентифікатора.',
            ),
          ),
          OtpInput(
            controller: _code,
            hasError: _error != null,
            enabled: !busy,
            onCompleted: (_) => _verify(pending),
          ),
          if (_error != null)
            AppAlert(message: _error!, tone: AppAlertTone.error)
          else if (isEmail)
            AppAlert(
              message:
                  _info ??
                  'Код підтвердження надіслано на ${pending.email}. '
                      'Він дійсний 5 хвилин.',
            ),
        ],
        footer: [
          AppButton(
            label: 'Підтвердити',
            loading: _loading,
            onPressed: busy ? null : () => _verify(pending),
          ),
          if (isEmail)
            AppButton(
              label: _cooldownLeft > 0
                  ? 'Надіслати код повторно ($_cooldownLeftс)'
                  : 'Надіслати код повторно',
              variant: AppButtonVariant.ghost,
              loading: _resending,
              onPressed: busy || _cooldownLeft > 0
                  ? null
                  : () => _resend(pending),
            )
          else
            Text(
              'Код змінюється кожні 30 секунд.',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(color: c.mutedForeground),
            ),
        ],
      ),
    );
  }
}
