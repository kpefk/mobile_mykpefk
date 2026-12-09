import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Рядок оцінки — компонент `ListItem/Grade`: назва `Body/Medium`, мета
/// `Caption`, оцінка `Mono/Value`; нижня рамка `border` (крім останнього).
class GradeListItem extends StatelessWidget {
  const GradeListItem({
    super.key,
    required this.title,
    required this.value,
    this.meta,
    this.divider = true,
  });

  final String title;
  final String? meta;
  final String value;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
      decoration: BoxDecoration(
        border: divider ? Border(bottom: BorderSide(color: c.border)) : null,
      ),
      child: Row(
        spacing: AppSpace.s3,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  title,
                  style: AppText.bodyMedium.copyWith(color: c.foreground),
                ),
                if (meta != null)
                  Text(
                    meta!,
                    style: AppText.caption.copyWith(color: c.mutedForeground),
                  ),
              ],
            ),
          ),
          Text(value, style: AppText.monoValue.copyWith(color: c.foreground)),
        ],
      ),
    );
  }
}
