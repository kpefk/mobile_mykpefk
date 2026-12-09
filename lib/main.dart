import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app/app.dart';
import 'core/config/env.dart';
import 'core/firebase/app_check.dart';
import 'core/push/firebase_push_messaging.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'uk_UA';
  // Назви днів і місяців для DateFormat (розклад, головна).
  await initializeDateFormatting('uk');
  _registerFontLicenses();

  try {
    Env.ensureValid();
  } on StateError catch (e) {
    runApp(_ConfigErrorApp(e.message));
    return;
  }

  _precacheSvgs();
  // Поки триває ініціалізація, на екрані лишається нативний splash.
  await initFirebase();
  // Push (Android): обробник фону, канали, локальні сповіщення. Дозвіл —
  // після входу.
  await initPush();
  runApp(const ProviderScope(child: MyKpefkApp()));
}

/// SVG завантажуються асинхронно: без попереднього кешу герб і логотип
/// Google на екрані входу з'являються на кадр пізніше за решту.
void _precacheSvgs() {
  for (final path in const [
    'assets/brand/kpefk-emblem.svg',
    'assets/brand/kpefk-emblem-white.svg',
    'assets/brand/google-g.svg',
  ]) {
    final loader = SvgAssetLoader(path);
    svg.cache.putIfAbsent(
      loader.cacheKey(null),
      () => loader.loadBytes(null),
    );
  }
}

/// Шрифти вбудовані в застосунок — їхня ліцензія (SIL OFL 1.1) має бути
/// видна на екрані ліцензій.
void _registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (family, file) in const [
      ('IBM Plex Sans', 'assets/fonts/OFL-IBMPlex.txt'),
      ('Fira Code', 'assets/fonts/OFL-FiraCode.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([family], await rootBundle.loadString(file));
    }
  });
}

/// Збірка без обов'язкових `--dart-define` — показуємо причину, а не білий екран.
class _ConfigErrorApp extends StatelessWidget {
  const _ConfigErrorApp(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    ),
  );
}
