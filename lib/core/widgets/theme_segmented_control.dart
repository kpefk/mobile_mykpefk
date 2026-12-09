import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'segmented_control.dart';

/// Вибір теми — компонент `SegmentedControl/Theme` (Value = Light / Dark /
/// System).
class ThemeSegmentedControl extends StatelessWidget {
  const ThemeSegmentedControl({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final ThemeMode value;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return AppSegmentedControl<ThemeMode>(
      selected: value,
      onChanged: onChanged,
      segments: const [
        Segment(value: ThemeMode.light, label: 'Світла', icon: LucideIcons.sun),
        Segment(value: ThemeMode.dark, label: 'Темна', icon: LucideIcons.moon),
        Segment(
          value: ThemeMode.system,
          label: 'Системна',
          icon: LucideIcons.layoutDashboard,
        ),
      ],
    );
  }
}
