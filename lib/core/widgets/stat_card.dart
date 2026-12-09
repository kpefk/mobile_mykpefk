import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum StatCardTone { normal, warning }

/// Показник — компонент `StatCard` (Tone = Default / Warning): підпис,
/// значення `Mono/Stat` і підказка `Caption`; картка з радіусом 18.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.hint,
    this.tone = StatCardTone.normal,
  });

  final String label;
  final String value;
  final String? hint;
  final StatCardTone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(AppRadius.x2l),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s1,
        children: [
          Text(label, style: AppText.body.copyWith(color: c.mutedForeground)),
          Text(
            value,
            style: AppText.monoStat.copyWith(
              color: tone == StatCardTone.warning ? c.warning : c.foreground,
            ),
          ),
          if (hint != null)
            Text(
              hint!,
              style: AppText.caption.copyWith(color: c.mutedForeground),
            ),
        ],
      ),
    );
  }
}

/// Два [StatCard] у рядку однакової висоти (ряд `KPI` у макетах).
class StatCardRow extends StatelessWidget {
  const StatCardRow({super.key, required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          Expanded(child: left),
          Expanded(child: right),
        ],
      ),
    );
  }
}
