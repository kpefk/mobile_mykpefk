import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../features/notifications/application/push_controller.dart';
import 'router.dart';
import 'theme_mode.dart';

class MyKpefkApp extends ConsumerWidget {
  const MyKpefkApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Push: реєстрація токена після входу, переходи з натискань.
    ref.watch(pushControllerProvider);
    return MaterialApp.router(
      title: 'MyKPEFK',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      locale: const Locale('uk', 'UA'),
      supportedLocales: const [Locale('uk', 'UA')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
