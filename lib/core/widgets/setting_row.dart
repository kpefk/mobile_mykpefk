import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_switch.dart';

/// Рядок налаштування — компонент `SettingRow`: підпис `Body/Medium`, опис
/// `Caption` і [AppSwitch] праворуч; нижня рамка (крім останнього).
class SettingRow extends StatelessWidget {
  const SettingRow({
    super.key,
    required this.label,
    required this.value,
    this.description,
    this.onChanged,
    this.locked = false,
    this.divider = true,
  });

  final String label;
  final String? description;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool locked;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = !locked && onChanged != null;
    return Semantics(
      toggled: locked || value,
      enabled: enabled,
      label: description == null ? label : '$label. $description',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged!(!value) : null,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
          decoration: BoxDecoration(
            border: divider
                ? Border(bottom: BorderSide(color: c.border))
                : null,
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
                      label,
                      style: AppText.bodyMedium.copyWith(color: c.foreground),
                    ),
                    if (description != null)
                      Text(
                        description!,
                        style: AppText.caption.copyWith(
                          color: c.mutedForeground,
                        ),
                      ),
                  ],
                ),
              ),
              AppSwitch(value: value, onChanged: onChanged, locked: locked),
            ],
          ),
        ),
      ),
    );
  }
}
