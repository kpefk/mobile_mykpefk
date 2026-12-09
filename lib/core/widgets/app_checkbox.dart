import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';

/// Прапорець із підписом — компонент `Checkbox` у Figma.
/// Натискається весь рядок, підпис може переноситися на кілька рядків.
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.hasError = false,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;

  /// Підсвітити рамку червоним (напр. не надано обов'язкову згоду).
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      checked: value,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: value ? c.primary : c.background,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: value
                      ? null
                      : Border.all(
                          color: hasError ? c.destructive : c.input,
                          width: 1.5,
                        ),
                ),
                child: value
                    ? Icon(
                        LucideIcons.check,
                        size: 14,
                        color: c.primaryForeground,
                      )
                    : null,
              ),
              Expanded(
                child: Text(
                  label,
                  style: AppText.bodyMedium.copyWith(color: c.foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
