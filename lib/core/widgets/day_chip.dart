import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// День тижня в стрічці розкладу — компонент `DayChip` (State = Active /
/// Inactive): 48×60, радіус 12, день `Caption`, число `Heading/H3`.
class DayChip extends StatelessWidget {
  const DayChip({
    super.key,
    required this.weekday,
    required this.day,
    required this.active,
    required this.onTap,
    this.semanticLabel,
    this.changeDot = false,
  });

  /// `Пн`.
  final String weekday;

  /// `8`.
  final String day;
  final bool active;
  final VoidCallback? onTap;

  /// Повна дата для читачів екрана.
  final String? semanticLabel;

  /// Бурштинова крапка 8 px у куті — у цей день є зміни в розкладі
  /// (макет «Розклад зі змінами»).
  final bool changeDot;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: active,
      label:
          '${semanticLabel ?? '$weekday $day'}${changeDot ? ', є зміни' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 48,
              height: 60,
              decoration: BoxDecoration(
                color: active ? c.primary : c.card,
                // Радіус 12 — як у компоненті DayChip (окремого токена немає).
                borderRadius: BorderRadius.circular(12),
                border: active ? null : Border.all(color: c.border),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 2,
                children: [
                  Text(
                    weekday,
                    style: AppText.caption.copyWith(
                      color: active ? c.primaryForeground : c.mutedForeground,
                    ),
                  ),
                  Text(
                    day,
                    style: AppText.h3.copyWith(
                      color: active ? c.primaryForeground : c.foreground,
                    ),
                  ),
                ],
              ),
            ),
            if (changeDot)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: c.warning,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.background, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
