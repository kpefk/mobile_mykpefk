import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum AppButtonVariant { primary, secondary, outline, ghost, destructive }

/// Кнопка — компонент `Button` у Figma (Variant × State).
///
/// Висота 48, радіус 10, текст `Label/Button`. `onPressed == null` →
/// стан Disabled; `loading` → індикатор замість тексту, натискання вимкнені.
class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.leading,
    this.loading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final Widget? leading;
  final bool loading;

  /// Розтягнути на всю ширину батька (так на всіх екранах авторизації).
  final bool expand;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (
      Color bg,
      Color fg,
      Color? border,
      Color pressedBg,
    ) = switch (widget.variant) {
      AppButtonVariant.primary => (
        c.primary,
        c.primaryForeground,
        null,
        c.primary.withValues(alpha: 0.88),
      ),
      AppButtonVariant.secondary => (
        c.secondary,
        c.secondaryForeground,
        null,
        c.border,
      ),
      AppButtonVariant.outline => (
        c.background,
        c.foreground,
        c.border,
        c.muted,
      ),
      AppButtonVariant.ghost => (
        Colors.transparent,
        c.foreground,
        null,
        c.muted,
      ),
      AppButtonVariant.destructive => (
        c.destructive,
        c.primaryForeground,
        null,
        c.destructive.withValues(alpha: 0.88),
      ),
    };

    final content = widget.loading
        ? SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpace.s2,
            children: [
              if (widget.leading != null)
                IconTheme.merge(
                  data: IconThemeData(color: fg, size: 20),
                  child: widget.leading!,
                ),
              Flexible(
                child: Text(
                  widget.label,
                  style: AppText.labelButton.copyWith(color: fg),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    final button = AnimatedContainer(
      duration: const Duration(milliseconds: 100),
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s5),
      decoration: BoxDecoration(
        color: _pressed ? pressedBg : bg,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: border == null ? null : Border.all(color: border),
      ),
      alignment: Alignment.center,
      child: content,
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _enabled ? widget.onPressed : null,
        onTapDown: _enabled ? (_) => _setPressed(true) : null,
        onTapUp: _enabled ? (_) => _setPressed(false) : null,
        onTapCancel: _enabled ? () => _setPressed(false) : null,
        child: Opacity(
          // Disabled — 50 %; під час завантаження кнопка лишається яскравою.
          opacity: widget.onPressed == null ? 0.5 : 1,
          child: widget.expand
              ? SizedBox(width: double.infinity, child: button)
              : button,
        ),
      ),
    );
  }
}
