import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Поле профілю — компонент `ProfileField`: підпис `Caption`, значення
/// `Body/Medium`.
class ProfileField extends StatelessWidget {
  const ProfileField({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(label, style: AppText.caption.copyWith(color: c.mutedForeground)),
        Text(value, style: AppText.bodyMedium.copyWith(color: c.foreground)),
      ],
    );
  }
}
