import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_checkbox.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/form_screen.dart';
import '../application/session_controller.dart';
import '../data/auth_repository.dart';
import 'validators.dart';

/// Реєстрація кабінету студента — Figma «Auth / Реєстрація».
///
/// Бекенд шукає студента в ЄДЕБО за РНОКПП → студентським квитком →
/// паспортом. Якщо немає ні РНОКПП, ні квитка, з'являються поля паспорта
/// (у макеті їх немає, але без жодного документа бекенд відмовить).
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _rnokpp = TextEditingController();
  final _ticketSerial = TextEditingController();
  final _ticketNumber = TextEditingController();
  final _passportSerial = TextEditingController();
  final _passportNumber = TextEditingController();

  bool _noRnokpp = false;
  bool _noTicket = false;
  bool _consent = false;
  bool _loading = false;

  final Map<String, String?> _errors = {};
  bool _consentError = false;
  String? _formError;

  bool get _needsPassport => _noRnokpp && _noTicket;

  @override
  void dispose() {
    for (final c in [
      _email,
      _password,
      _rnokpp,
      _ticketSerial,
      _ticketNumber,
      _passportSerial,
      _passportNumber,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _validate() {
    _errors
      ..clear()
      ..['email'] = AuthValidators.email(_email.text)
      ..['password'] = AuthValidators.newPassword(_password.text);
    if (!_noRnokpp) _errors['rnokpp'] = AuthValidators.rnokpp(_rnokpp.text);
    if (!_noTicket) {
      _errors['ticketSerial'] = AuthValidators.required(
        _ticketSerial.text,
        'Вкажіть серію',
      );
      _errors['ticketNumber'] = AuthValidators.required(
        _ticketNumber.text,
        'Вкажіть номер',
      );
    }
    if (_needsPassport) {
      _errors['passportNumber'] = AuthValidators.required(
        _passportNumber.text,
        'Вкажіть номер паспорта або ID-картки',
      );
    }
    _consentError = !_consent;
    return _errors.values.every((e) => e == null) && !_consentError;
  }

  Future<void> _submit() async {
    final valid = _validate();
    setState(() => _formError = null);
    if (!valid) return;

    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await ref
          .read(sessionProvider.notifier)
          .register(
            RegistrationData(
              email: _email.text.trim(),
              password: _password.text,
              consent: _consent,
              noRnokpp: _noRnokpp,
              rnokpp: _rnokpp.text.trim(),
              noStudentTicket: _noTicket,
              ticketSerial: _ticketSerial.text.trim().toUpperCase(),
              ticketNumber: _ticketNumber.text.trim(),
              passportSerial: _needsPassport
                  ? _passportSerial.text.trim().toUpperCase()
                  : null,
              passportNumber: _needsPassport
                  ? _passportNumber.text.trim()
                  : null,
            ),
          );
      // Успіх: сесія відкрита, маршрутизатор переведе на головну.
    } on ApiException catch (e) {
      if (mounted) setState(() => _formError = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = !_loading;
    return FormScreen(
      topPadding: AppSpace.s2,
      content: [
        const ScreenHeading(
          title: 'Реєстрація кабінету студента',
          description: Text(
            'Заповніть форму нижче, щоб створити свій електронний кабінет студента.',
          ),
        ),
        AutofillGroup(
          child: Column(
            spacing: AppSpace.s4,
            children: [
              AppTextField(
                label: 'Логін (адреса електронної пошти)',
                required: true,
                controller: _email,
                hint: 'student@kpefk.com.ua',
                leadingIcon: LucideIcons.mail,
                errorText: _errors['email'],
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                enabled: enabled,
              ),
              AppTextField(
                label: 'Пароль',
                required: true,
                controller: _password,
                hint: 'Придумайте надійний пароль',
                leadingIcon: LucideIcons.lock,
                obscurable: true,
                errorText: _errors['password'],
                helperText: _errors['password'] == null
                    ? 'Мінімум 8 символів, великі й малі літери та цифри.'
                    : null,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                enabled: enabled,
              ),
            ],
          ),
        ),
        AppTextField(
          label: 'РНОКПП',
          required: !_noRnokpp,
          controller: _rnokpp,
          hint: '1234567890',
          errorText: _noRnokpp ? null : _errors['rnokpp'],
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          enabled: enabled && !_noRnokpp,
        ),
        AppCheckbox(
          label: 'РНОКПП відсутній',
          value: _noRnokpp,
          onChanged: enabled ? (v) => setState(() => _noRnokpp = v) : null,
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s3,
          children: [
            SizedBox(
              width: 120,
              child: AppTextField(
                label: 'Серія квитка',
                required: !_noTicket,
                controller: _ticketSerial,
                hint: 'КВ',
                errorText: _noTicket ? null : _errors['ticketSerial'],
                textCapitalization: TextCapitalization.characters,
                enabled: enabled && !_noTicket,
              ),
            ),
            Expanded(
              child: AppTextField(
                label: 'Номер квитка',
                required: !_noTicket,
                controller: _ticketNumber,
                hint: '12345678',
                errorText: _noTicket ? null : _errors['ticketNumber'],
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                enabled: enabled && !_noTicket,
              ),
            ),
          ],
        ),
        AppCheckbox(
          label: 'Студентський квиток відсутній',
          value: _noTicket,
          onChanged: enabled ? (v) => setState(() => _noTicket = v) : null,
        ),
        if (_needsPassport)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s3,
            children: [
              SizedBox(
                width: 120,
                child: AppTextField(
                  label: 'Серія',
                  controller: _passportSerial,
                  hint: 'АА',
                  helperText: 'Для ID-картки — порожньо',
                  textCapitalization: TextCapitalization.characters,
                  enabled: enabled,
                ),
              ),
              Expanded(
                child: AppTextField(
                  label: 'Номер паспорта',
                  required: true,
                  controller: _passportNumber,
                  hint: '123456789',
                  errorText: _errors['passportNumber'],
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  enabled: enabled,
                ),
              ),
            ],
          ),
        AppCheckbox(
          label:
              'Надаю згоду на обробку персональних даних згідно із Законом '
              'України «Про захист персональних даних»',
          value: _consent,
          hasError: _consentError,
          onChanged: enabled
              ? (v) => setState(() {
                  _consent = v;
                  if (v) _consentError = false;
                })
              : null,
        ),
        if (_formError != null)
          AppAlert(message: _formError!, tone: AppAlertTone.error),
        AppButton(
          label: 'Зареєструватися',
          loading: _loading,
          onPressed: enabled ? _submit : null,
        ),
        InlineLink(
          prefix: 'Вже маєте акаунт?',
          link: 'Увійти',
          onTap: () => context.go(Routes.login),
        ),
      ],
    );
  }
}
