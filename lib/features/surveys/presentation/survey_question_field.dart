import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_checkbox.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/filter_chip.dart';
import '../../../core/widgets/search_picker_sheet.dart';
import '../domain/survey.dart';

/// Картка питання опитування з полем відповіді за типом:
/// зірки (RATING), шкала (SCALE), один/кілька варіантів, спадний список,
/// короткий текст і абзац.
class SurveyQuestionField extends StatelessWidget {
  const SurveyQuestionField({
    super.key,
    required this.index,
    required this.question,
    required this.answer,
    required this.onChanged,
    this.error,
    this.enabled = true,
  });

  final int index;
  final SurveyQuestion question;
  final SurveyAnswer answer;
  final ValueChanged<SurveyAnswer> onChanged;
  final String? error;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final q = question;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          Text.rich(
            TextSpan(
              text: '$index. ${q.text}',
              children: [
                if (q.required)
                  TextSpan(text: ' *', style: TextStyle(color: c.destructive)),
              ],
            ),
            style: AppText.bodyMedium.copyWith(color: c.foreground),
          ),
          if (q.type == QuestionType.multiChoice)
            Text(
              'Можна обрати кілька',
              style: AppText.caption.copyWith(color: c.mutedForeground),
            ),
          _input(context),
          if (error != null)
            Text(error!, style: AppText.caption.copyWith(color: c.destructive)),
        ],
      ),
    );
  }

  Widget _input(BuildContext context) {
    final c = context.colors;
    final q = question;
    switch (q.type) {
      case QuestionType.rating:
        return Row(
          children: [
            for (var v = 1; v <= SurveyLimits.ratingMax; v++)
              Semantics(
                button: true,
                selected: answer.value == v,
                label: '$v з ${SurveyLimits.ratingMax}',
                excludeSemantics: true,
                child: IconButton(
                  onPressed: enabled
                      ? () => onChanged(SurveyAnswer(value: v))
                      : null,
                  icon: Icon(
                    LucideIcons.star,
                    size: 32,
                    color: (answer.value ?? 0) >= v ? c.warning : c.border,
                    fill: (answer.value ?? 0) >= v ? 1 : 0,
                  ),
                ),
              ),
          ],
        );
      case QuestionType.scale:
        final (min, max) = q.range;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s2,
          children: [
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: [
                for (var v = min; v <= max; v++)
                  AppFilterChip(
                    label: '$v',
                    active: answer.value == v,
                    onTap: enabled
                        ? () => onChanged(SurveyAnswer(value: v))
                        : null,
                  ),
              ],
            ),
            if (q.scaleMinLabel != null || q.scaleMaxLabel != null)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      q.scaleMinLabel == null ? '' : '$min — ${q.scaleMinLabel}',
                      style: AppText.caption.copyWith(color: c.mutedForeground),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      q.scaleMaxLabel == null ? '' : '$max — ${q.scaleMaxLabel}',
                      textAlign: TextAlign.end,
                      style: AppText.caption.copyWith(color: c.mutedForeground),
                    ),
                  ),
                ],
              ),
          ],
        );
      case QuestionType.singleChoice:
        return Column(
          children: [
            for (final o in q.options)
              _RadioRow(
                label: o.text,
                selected: answer.optionIds.contains(o.id),
                onTap: enabled
                    ? () => onChanged(SurveyAnswer(optionIds: {o.id}))
                    : null,
              ),
          ],
        );
      case QuestionType.multiChoice:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s2,
          children: [
            for (final o in q.options)
              AppCheckbox(
                label: o.text,
                value: answer.optionIds.contains(o.id),
                onChanged: enabled
                    ? (v) => onChanged(
                        SurveyAnswer(
                          optionIds: v
                              ? {...answer.optionIds, o.id}
                              : ({...answer.optionIds}..remove(o.id)),
                        ),
                      )
                    : null,
              ),
          ],
        );
      case QuestionType.dropdown:
        final selected = q.options
            .where((o) => answer.optionIds.contains(o.id))
            .firstOrNull;
        return InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: enabled
              ? () async {
                  final id = await showSearchPicker<String>(
                    context,
                    title: q.text,
                    searchHint: 'Варіант',
                    selected: selected?.id,
                    options: [
                      for (final o in q.options)
                        PickerOption(value: o.id, title: o.text),
                    ],
                  );
                  if (id != null) onChanged(SurveyAnswer(optionIds: {id}));
                }
              : null,
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: c.background,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: c.input),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    selected?.text ?? 'Оберіть варіант',
                    style: AppText.bodyLarge.copyWith(
                      color: selected == null ? c.mutedForeground : c.foreground,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(LucideIcons.chevronDown, size: 20, color: c.mutedForeground),
              ],
            ),
          ),
        );
      case QuestionType.text:
      case QuestionType.paragraph:
        return AppTextField(
          label: 'Відповідь',
          hint: 'Ваша відповідь',
          enabled: enabled,
          maxLines: q.type == QuestionType.paragraph ? 6 : 1,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (v) => onChanged(SurveyAnswer(text: v)),
        );
      case QuestionType.unknown:
        return Text(
          'Цей тип питання застосунок поки не підтримує — його можна пропустити.',
          style: AppText.caption.copyWith(color: c.mutedForeground),
        );
    }
  }
}

class _RadioRow extends StatelessWidget {
  const _RadioRow({required this.label, required this.selected, this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpace.tapTarget),
          child: Row(
            spacing: AppSpace.s3,
            children: [
              Icon(
                selected ? LucideIcons.circleDot : LucideIcons.circle,
                size: 20,
                color: selected ? c.primary : c.mutedForeground,
              ),
              Expanded(
                child: Text(
                  label,
                  style: AppText.body.copyWith(color: c.foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
