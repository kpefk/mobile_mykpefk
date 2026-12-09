import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// Поле одноразового коду — ряд компонентів `OtpCell` (Filled / Active / Empty).
///
/// Під клітинками — один прихований [TextField], тож працюють вставка з
/// буфера й автозаповнення коду з SMS/пошти (`AutofillHints.oneTimeCode`).
class OtpInput extends StatefulWidget {
  const OtpInput({
    super.key,
    required this.controller,
    this.length = 6,
    this.onCompleted,
    this.hasError = false,
    this.autofocus = true,
    this.enabled = true,
  });

  final TextEditingController controller;
  final int length;
  final ValueChanged<String>? onCompleted;
  final bool hasError;
  final bool autofocus;
  final bool enabled;

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
    _focusNode.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _focusNode.dispose();
    super.dispose();
  }

  void _onChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final code = widget.controller.text;

    return Semantics(
      label: 'Код підтвердження, ${widget.length} цифр',
      textField: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _focusNode.requestFocus(),
        child: Stack(
          children: [
            // Невидиме поле, що приймає введення.
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focusNode,
                  enabled: widget.enabled,
                  autofocus: widget.autofocus,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  showCursor: false,
                  enableInteractiveSelection: false,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(widget.length),
                  ],
                  onChanged: (value) {
                    if (value.length == widget.length) {
                      widget.onCompleted?.call(value);
                    }
                  },
                ),
              ),
            ),
            IgnorePointer(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 10,
                children: [
                  for (var i = 0; i < widget.length; i++)
                    _Cell(
                      digit: i < code.length ? code[i] : '',
                      active:
                          _focusNode.hasFocus &&
                          (i == code.length ||
                              (code.length == widget.length &&
                                  i == widget.length - 1)),
                      hasError: widget.hasError,
                      colors: c,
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

class _Cell extends StatelessWidget {
  const _Cell({
    required this.digit,
    required this.active,
    required this.hasError,
    required this.colors,
  });

  final String digit;
  final bool active;
  final bool hasError;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    final borderColor = hasError
        ? colors.destructive
        : active
        ? colors.primary
        : colors.input;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 100),
      width: 48,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: borderColor, width: active ? 1.5 : 1),
      ),
      // letterSpacing з Mono/OTP розраховане на рядок; в окремій клітинці
      // воно лише зсуває цифру, тому обнуляємо.
      child: Text(
        digit,
        style: AppText.monoOtp.copyWith(
          color: colors.foreground,
          letterSpacing: 0,
        ),
      ),
    );
  }
}
