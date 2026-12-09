import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';

/// Заголовок секції — компонент `SectionHeader`: `Heading/H3`, опис
/// `Caption` і посилання `Body/Medium` primary зі стрілкою 14 px.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.description,
    this.link,
    this.onLink,
  });

  final String title;
  final String? description;
  final String? link;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s3,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppText.h3.copyWith(color: c.foreground),
                ),
              ),
              if (description != null)
                Text(
                  description!,
                  style: AppText.caption.copyWith(color: c.mutedForeground),
                ),
            ],
          ),
        ),
        if (link != null)
          Semantics(
            link: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onLink,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpace.s1,
                children: [
                  Text(
                    link!,
                    style: AppText.bodyMedium.copyWith(color: c.primary),
                  ),
                  Icon(LucideIcons.arrowRight, size: 14, color: c.primary),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
