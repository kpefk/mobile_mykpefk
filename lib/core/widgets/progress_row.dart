import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Рядок прогресу — компонент `AttendanceRow` (Tone = Default / Warning;
/// картка «Відвідуваність» на головній): назва
/// `Body/Default`, відсоток `Mono/Value`, смуга 6 px на `muted`.
/// [warning] фарбує відсоток і смугу в `warning`.
class ProgressRow extends StatelessWidget {
  const ProgressRow({
    super.key,
    required this.label,
    required this.percent,
    this.warning = false,
    this.valueLabel,
  });

  final String label;

  /// 0…100.
  final int percent;
  final bool warning;

  /// Підпис праворуч замість `percent%` (напр. кількість `1 046`), смуга —
  /// все одно за [percent].
  final String? valueLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = warning ? c.warning : c.primary;
    return Semantics(
      label: '$label: ${valueLabel ?? '$percent%'}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppText.body.copyWith(color: c.mutedForeground),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                valueLabel ?? '$percent%',
                style: AppText.monoValue.copyWith(
                  color: warning ? c.warning : c.foreground,
                ),
              ),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: Container(
              height: 6,
              color: c.muted,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: (percent.clamp(0, 100)) / 100,
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
