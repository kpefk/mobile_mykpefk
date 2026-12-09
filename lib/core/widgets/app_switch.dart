import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Перемикач — компонент `Switch` (State = On / Off / Locked): 51×31,
/// «пігулка» `primary`/`input`, біла кнопка 27. Locked — увімкнений і
/// недоступний для зміни (напр. сповіщення безпеки).
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.value,
    this.onChanged,
    this.locked = false,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final on = locked || value;
    final enabled = !locked && onChanged != null;
    return Opacity(
      opacity: locked ? 0.5 : 1,
      child: GestureDetector(
        onTap: enabled ? () => onChanged!(!value) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 51,
          height: 31,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: on ? c.primary : c.input,
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 150),
            alignment: on ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 27,
              height: 27,
              decoration: BoxDecoration(
                // Кнопка завжди біла, як у макеті (обидві теми).
                color: c.primaryForeground,
                shape: BoxShape.circle,
                boxShadow: AppShadows.sm,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
