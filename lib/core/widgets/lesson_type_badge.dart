import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Варіанти `LessonTypeBadge` у Figma. Типи занять бекенду, яких немає в
/// макеті (консультація, контроль тощо), показуються нейтральним [seminar].
enum LessonTypeTone { lecture, practice, lab, seminar }

/// Бейдж типу заняття — компонент `LessonTypeBadge` (висота 20, радіус 6,
/// текст 12/Medium).
class LessonTypeBadge extends StatelessWidget {
  const LessonTypeBadge({super.key, required this.label, required this.tone});

  final String label;
  final LessonTypeTone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color bg, Color fg) = switch (tone) {
      LessonTypeTone.lecture => (c.primaryLight, c.primary),
      LessonTypeTone.practice => (c.success.withValues(alpha: 0.12), c.success),
      LessonTypeTone.lab => (c.teal.withValues(alpha: 0.12), c.teal),
      LessonTypeTone.seminar => (c.secondary, c.secondaryForeground),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s2, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        label,
        style: AppText.caption.copyWith(color: fg, fontWeight: FontWeight.w500),
      ),
    );
  }
}
