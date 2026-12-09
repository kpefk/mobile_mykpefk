import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Фільтр-чип — компонент `FilterChip` (State = Active / Inactive):
/// «пігулка» з підписом `Body/Medium` і лічильником `Caption`; активний —
/// заливка `foreground` з текстом кольору фону.
class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
    this.count,
  });

  final String label;
  final int? count;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: active,
      label: count == null ? label : '$label, $count',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: AppSpace.s2,
          ),
          decoration: BoxDecoration(
            color: active ? c.foreground : c.card,
            borderRadius: BorderRadius.circular(AppRadius.full),
            border: active ? null : Border.all(color: c.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Text(
                label,
                style: AppText.bodyMedium.copyWith(
                  color: active ? c.background : c.foreground,
                ),
              ),
              if (count != null)
                Text(
                  '$count',
                  style: AppText.caption.copyWith(
                    color: active ? c.background : c.mutedForeground,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
