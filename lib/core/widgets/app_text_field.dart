import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';

/// Текстове поле — компонент `TextField` у Figma.
///
/// Мітка (`Label/Field`) з червоною зірочкою для обов'язкових полів і
/// необов'язковим посиланням праворуч («Забули пароль?»), поле висотою 48 з
/// іконками 20 px, під полем — підказка або текст помилки.
/// Стани Default / Focused / Filled / Error / Disabled визначаються самі.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.errorText,
    this.helperText,
    this.required = false,
    this.enabled = true,
    this.obscurable = false,
    this.leadingIcon,
    this.linkLabel,
    this.onLinkTap,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.maxLines = 1,
  });

  final String label;

  /// Більше 1 — багаторядкове поле (абзац), висота росте від 3 рядків.
  final int maxLines;
  final TextEditingController? controller;
  final String? hint;
  final String? errorText;
  final String? helperText;
  final bool required;
  final bool enabled;

  /// Поле пароля: текст прихований, праворуч кнопка «показати».
  final bool obscurable;
  final IconData? leadingIcon;
  final String? linkLabel;
  final VoidCallback? onLinkTap;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  FocusNode? _ownFocusNode;
  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  bool _obscured = true;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocusNode)?.removeListener(_onFocusChange);
      _focusNode.addListener(_onFocusChange);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _ownFocusNode?.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasError = widget.errorText != null;
    final borderColor = hasError
        ? c.destructive
        : _focused
        ? c.ring
        : c.input;
    final glow = hasError
        ? AppShadows.focusRing(c.destructive)
        : _focused
        ? AppShadows.focusRing(c.ring)
        : const <BoxShadow>[];

    final belowText = widget.errorText ?? widget.helperText;

    return Opacity(
      opacity: widget.enabled ? 1 : 0.6,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s2,
        children: [
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: widget.label,
                    children: [
                      if (widget.required)
                        TextSpan(
                          text: ' *',
                          style: TextStyle(color: c.destructive),
                        ),
                    ],
                  ),
                  style: AppText.labelField.copyWith(color: c.foreground),
                ),
              ),
              if (widget.linkLabel != null)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onLinkTap,
                  child: Text(
                    widget.linkLabel!,
                    style: AppText.body.copyWith(color: c.mutedForeground),
                  ),
                ),
            ],
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            height: widget.maxLines == 1 ? 48 : null,
            padding: EdgeInsets.symmetric(
              horizontal: 14,
              vertical: widget.maxLines == 1 ? 0 : AppSpace.s3,
            ),
            decoration: BoxDecoration(
              color: widget.enabled ? c.background : c.muted,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: borderColor),
              boxShadow: glow,
            ),
            child: Row(
              spacing: 10,
              children: [
                if (widget.leadingIcon != null)
                  Icon(widget.leadingIcon, size: 20, color: c.mutedForeground),
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    obscureText: widget.obscurable && _obscured,
                    enableSuggestions: !widget.obscurable,
                    autocorrect: !widget.obscurable,
                    keyboardType: widget.maxLines == 1
                        ? widget.keyboardType
                        : TextInputType.multiline,
                    maxLines: widget.maxLines,
                    minLines: widget.maxLines == 1 ? null : 3,
                    textInputAction: widget.textInputAction,
                    autofillHints: widget.autofillHints,
                    inputFormatters: widget.inputFormatters,
                    textCapitalization: widget.textCapitalization,
                    onChanged: widget.onChanged,
                    onSubmitted: widget.onSubmitted,
                    style: AppText.bodyLarge.copyWith(color: c.foreground),
                    cursorColor: c.primary,
                    decoration: InputDecoration.collapsed(
                      hintText: widget.hint,
                      hintStyle: AppText.bodyLarge.copyWith(
                        color: c.mutedForeground,
                      ),
                    ),
                  ),
                ),
                if (widget.obscurable)
                  Semantics(
                    button: true,
                    label: _obscured ? 'Показати пароль' : 'Сховати пароль',
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.enabled
                          ? () => setState(() => _obscured = !_obscured)
                          : null,
                      child: SizedBox(
                        width: 28,
                        height: 44,
                        child: Icon(
                          _obscured ? LucideIcons.eye : LucideIcons.eyeOff,
                          size: 20,
                          color: c.foreground,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (belowText != null)
            Text(
              belowText,
              style: AppText.caption.copyWith(
                color: hasError ? c.destructive : c.mutedForeground,
              ),
            ),
        ],
      ),
    );
  }
}
