import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';
import 'change_badge.dart';
import 'lesson_type_badge.dart';

/// Стани компонента `LessonCard` (`59:445`).
enum LessonCardState {
  /// Звичайна пара.
  normal,

  /// Пара йде зараз: рамка й смуга `primary` 1.5 px, час початку `primary`.
  now,

  /// Зміна (заміна викладача, аудиторії, перенесення): рамка `warning`.
  changed,

  /// Скасовано: фон `surface-subtle`, рамка `destructive`, приглушений текст.
  cancelled,
}

/// Картка заняття — компонент `LessonCard`: колонка часу (пара, початок
/// `Mono/Value`, кінець), вертикальна смуга 3 px і вміст — бейджі, назва
/// `Heading/H3`, аудиторія й викладач, а для змін — примітка.
class LessonCard extends StatelessWidget {
  const LessonCard({
    super.key,
    required this.state,
    required this.slotLabel,
    required this.subject,
    this.start,
    this.end,
    this.typeLabel,
    this.typeTone = LessonTypeTone.seminar,
    this.room,
    this.teacher,
    this.period,
    this.changeType,
    this.note,
    this.onTap,
  });

  final LessonCardState state;

  /// `2 пара`.
  final String slotLabel;
  final String? start;
  final String? end;
  final String subject;
  final String? typeLabel;
  final LessonTypeTone typeTone;

  /// `Ауд. 305`.
  final String? room;

  /// `Мельник А. С.`
  final String? teacher;

  /// Періодичність у тижневому розкладі: `Непарні тижні · 1 підгр.`.
  final String? period;

  /// Бейдж зміни (для станів [LessonCardState.changed] і
  /// [LessonCardState.cancelled]).
  final ChangeBadgeType? changeType;

  /// Примітка під метаданими: `ауд. 214 → ауд. 305`.
  final String? note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (
      Color border,
      double borderWidth,
      Color rule,
      Color bg,
    ) = switch (state) {
      LessonCardState.normal => (c.border, 1.0, c.border, c.card),
      LessonCardState.now => (c.primary, 1.5, c.primary, c.card),
      LessonCardState.changed => (c.warning, 1.5, c.warning, c.card),
      LessonCardState.cancelled => (
        c.destructive,
        1.5,
        c.destructive,
        c.surfaceSubtle,
      ),
    };
    final cancelled = state == LessonCardState.cancelled;
    final noteColor = cancelled ? c.destructive : c.warning;
    final effectiveChange =
        changeType ?? (cancelled ? ChangeBadgeType.cancelled : null);

    final badges = <Widget>[
      if (typeLabel != null) LessonTypeBadge(label: typeLabel!, tone: typeTone),
      if (effectiveChange != null) ChangeBadge(type: effectiveChange),
    ];

    final meta = <Widget>[
      if (room != null) _MetaItem(icon: LucideIcons.doorOpen, text: room!),
      if (teacher != null) _MetaItem(icon: LucideIcons.user, text: teacher!),
      if (period != null) _MetaItem(icon: LucideIcons.repeat, text: period!),
    ];

    final card = Container(
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: border, width: borderWidth),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s3,
          children: [
            SizedBox(
              width: 48,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    slotLabel,
                    style: AppText.caption.copyWith(color: c.mutedForeground),
                  ),
                  Text(
                    start ?? '—',
                    style: AppText.monoValue.copyWith(
                      color: switch (state) {
                        LessonCardState.now => c.primary,
                        LessonCardState.cancelled => c.mutedForeground,
                        _ => c.foreground,
                      },
                    ),
                  ),
                  if (end != null)
                    Text(
                      end!,
                      style: AppText.caption.copyWith(color: c.mutedForeground),
                    ),
                ],
              ),
            ),
            Container(
              width: 3,
              decoration: BoxDecoration(
                color: rule,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  if (badges.isNotEmpty)
                    Wrap(spacing: 6, runSpacing: 6, children: badges),
                  Text(
                    subject,
                    style: AppText.h3.copyWith(
                      color: cancelled ? c.mutedForeground : c.foreground,
                    ),
                  ),
                  if (meta.isNotEmpty)
                    Wrap(spacing: AppSpace.s3, runSpacing: 2, children: meta),
                  if (note != null &&
                      (state == LessonCardState.changed || cancelled))
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s2,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: noteColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 6,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Icon(
                              cancelled
                                  ? LucideIcons.info
                                  : LucideIcons.arrowRight,
                              size: 14,
                              color: noteColor,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              note!,
                              style: AppText.body.copyWith(color: c.foreground),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Semantics(
      container: true,
      button: onTap != null,
      child: onTap == null
          ? card
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: card,
            ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.s1,
      children: [
        Icon(icon, size: 16, color: c.mutedForeground),
        Text(text, style: AppText.body.copyWith(color: c.mutedForeground)),
      ],
    );
  }
}
