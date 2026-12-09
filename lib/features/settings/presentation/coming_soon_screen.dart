import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/main_app_bar.dart';
import '../../../core/widgets/state_views.dart';

/// Тимчасовий екран для маршрутів, які вже приходять у push-сповіщеннях
/// (напр. `/settings/security`), але ще не реалізовані.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TopBar(title: title, onBack: () => backOrHome(context)),
      body: const Center(
        child: MessageView(
          icon: LucideIcons.construction,
          title: 'Скоро буде',
          message:
              'Цей розділ з\'явиться в наступних версіях застосунку. '
              'Поки що скористайтеся вебкабінетом.',
        ),
      ),
    );
  }
}

/// Повідомлення про розділ, якого ще немає в застосунку.
void showComingSoon(BuildContext context, String feature) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text('«$feature» з\'явиться в наступних версіях.')),
    );
}

/// Повідомлення про розділ, недоступний для ролі (пояснення — [message]).
void showUnavailable(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Повідомлення про розділ, який лишається лише у вебкабінеті.
void showWebOnly(BuildContext context, String feature) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text('«$feature» доступно у вебкабінеті.')),
    );
}

/// Вкладка без функціональності в застосунку (для ролі ще не реалізована
/// або лишається у вебкабінеті): заголовок вкладки й пояснення.
class TabPlaceholderScreen extends StatelessWidget {
  const TabPlaceholderScreen({
    super.key,
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MainAppBar(title: title),
      body: Center(
        child: MessageView(
          icon: LucideIcons.monitor,
          title: 'Доступно у вебкабінеті',
          message: message,
        ),
      ),
    );
  }
}
