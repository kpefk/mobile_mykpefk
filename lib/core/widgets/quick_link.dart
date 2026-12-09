import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Швидкий перехід — компонент `QuickLink`: висота 52, іконка 20, радіус 10.
class QuickLink extends StatelessWidget {
  const QuickLink({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: c.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
            child: Row(
              spacing: 10,
              children: [
                Icon(icon, size: 20, color: c.mutedForeground),
                Expanded(
                  child: Text(
                    label,
                    style: AppText.body.copyWith(color: c.foreground),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
