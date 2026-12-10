import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Відкриває посилання поза застосунком (браузер, переглядач PDF).
/// Повертає `false`, якщо жоден застосунок не взявся його відкрити.
typedef LinkOpener = Future<bool> Function(Uri uri);

/// Провайдер, щоб у тестах підмінити справжній `url_launcher`.
final linkOpenerProvider = Provider<LinkOpener>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);
