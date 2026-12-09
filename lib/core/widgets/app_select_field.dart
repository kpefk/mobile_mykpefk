import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';

/// Поле вибору в стилі [AppTextField] (мітка, рамка 48 px, підказка або
/// помилка під полем): показує обране значення, натискання відкриває
/// шторку вибору (`showSearchPicker`). Без макета — з токенів `TextField`.
class AppSelectField extends StatelessWidget {
  const AppSelectField({
    super.key,
    required this.label,
    required this.onTap,
    this.value,
    this.placeholder = 'Оберіть',
    this.helperText,
    this.errorText,
    this.required = false,
    this.enabled = true,
    this.loading = false,
    this.onClear,
  });

  final String label;
  final String? value;
  final String placeholder;
  final String? helperText;
  final String? errorText;
  final bool required;
  final bool enabled;

  /// Варіанти ще завантажуються — індикатор замість шеврона.
  final bool loading;
  final VoidCallback? onTap;

  /// Кнопка «очистити» (для необов'язкових полів).
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasError = errorText != null;
    final below = errorText ?? helperText;
    final active = enabled && !loading;
    return Opacity(
      opacity: enabled ? 1 : 0.6,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s2,
        children: [
          Text.rich(
            TextSpan(
              text: label,
              children: [
                if (required)
                  TextSpan(
                    text: ' *',
                    style: TextStyle(color: c.destructive),
                  ),
              ],
            ),
            style: AppText.labelField.copyWith(color: c.foreground),
          ),
          Semantics(
            button: true,
            label: '$label: ${value ?? placeholder}',
            excludeSemantics: true,
            child: Material(
              color: enabled ? c.background : c.muted,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                side: BorderSide(color: hasError ? c.destructive : c.input),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: active ? onTap : null,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.only(left: 14, right: AppSpace.s2),
                  child: Row(
                    spacing: AppSpace.s2,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpace.s3,
                          ),
                          child: Text(
                            value ?? placeholder,
                            style: AppText.bodyLarge.copyWith(
                              color: value == null
                                  ? c.mutedForeground
                                  : c.foreground,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      if (loading)
                        const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else if (value != null && onClear != null && enabled)
                        IconButton(
                          tooltip: 'Очистити',
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            LucideIcons.x,
                            size: 18,
                            color: c.mutedForeground,
                          ),
                          onPressed: onClear,
                        )
                      else
                        Icon(
                          LucideIcons.chevronDown,
                          size: 20,
                          color: c.mutedForeground,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (below != null)
            Text(
              below,
              style: AppText.caption.copyWith(
                color: hasError ? c.destructive : c.mutedForeground,
              ),
            ),
        ],
      ),
    );
  }
}
