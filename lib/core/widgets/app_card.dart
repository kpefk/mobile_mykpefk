import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Картка-контейнер екранів (`Grades card`, `Study card`, `Account card` у
/// Figma): фон `card`, рамка `border` 1 px, радіус 14.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.s4),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.border),
      ),
      child: child,
    );
  }
}
