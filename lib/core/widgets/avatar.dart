import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Аватар з ініціалами — компонент `Avatar` (44 px; у шапці профілю — 72).
/// Ініціали 14/SemiBold `primary` масштабуються разом із розміром.
class AppAvatar extends StatelessWidget {
  const AppAvatar({super.key, required this.initials, this.size = 44});

  final String initials;
  final double size;

  /// `Коваль Олена Вікторівна` → `КО`; email → перша літера.
  static String initialsOf(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    final letters = parts.take(2).map((p) => p.characters.first.toUpperCase());
    return letters.join();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.primaryLight, shape: BoxShape.circle),
      child: Text(
        initials,
        style: AppText.bodyMedium.copyWith(
          color: c.primary,
          fontWeight: FontWeight.w600,
          fontSize: 14 * size / 44,
          height: 20 / 14,
        ),
      ),
    );
  }
}
