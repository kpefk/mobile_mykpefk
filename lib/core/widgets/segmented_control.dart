import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Сегмент [AppSegmentedControl].
class Segment<T> {
  const Segment({required this.value, required this.label, this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// Перемикач сегментів — як `SegmentedControl/Theme` і перемикач семестрів
/// на екрані «Успішність»: підкладка `muted` (радіус 10, поля 4), вибраний
/// сегмент — `card` (радіус 8), підписи `Body/Medium`.
class AppSegmentedControl<T> extends StatelessWidget {
  const AppSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  final List<Segment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpace.s1),
      decoration: BoxDecoration(
        color: c.muted,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        spacing: AppSpace.s1,
        children: [
          for (final s in segments)
            Expanded(
              child: _SegmentButton(
                segment: s,
                active: s.value == selected,
                onTap: () => onChanged(s.value),
              ),
            ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.segment,
    required this.active,
    required this.onTap,
  });

  final Segment<Object?> segment;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = active ? c.foreground : c.mutedForeground;
    return Semantics(
      button: true,
      selected: active,
      label: segment.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s2),
          decoration: BoxDecoration(
            color: active ? c.card : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.md),
            boxShadow: active ? AppShadows.sm : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              if (segment.icon != null) Icon(segment.icon, size: 16, color: fg),
              Flexible(
                child: Text(
                  segment.label,
                  style: AppText.bodyMedium.copyWith(color: fg),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
