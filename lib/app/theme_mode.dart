import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Збереження вибраної теми між запусками. Використовує вже наявний
/// `flutter_secure_storage` (окремий пакет налаштувань не потрібен).
class ThemePreferenceStore {
  const ThemePreferenceStore([this._storage = const FlutterSecureStorage()]);

  static const _key = 'settings.themeMode';

  final FlutterSecureStorage _storage;

  Future<ThemeMode?> read() async {
    try {
      final v = await _storage.read(key: _key);
      return ThemeMode.values.where((m) => m.name == v).firstOrNull;
    } on Object {
      return null;
    }
  }

  Future<void> write(ThemeMode mode) async {
    try {
      await _storage.write(key: _key, value: mode.name);
    } on Object {
      // Не вдалося зберегти — тема діятиме до перезапуску.
    }
  }
}

final themePreferenceStoreProvider = Provider<ThemePreferenceStore>(
  (ref) => const ThemePreferenceStore(),
);

/// Тема застосунку: світла / темна / системна (типово). Перемикач —
/// `SegmentedControl/Theme` на екрані «Профіль».
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  bool _changed = false;

  @override
  ThemeMode build() {
    _restore();
    return ThemeMode.system;
  }

  Future<void> _restore() async {
    final saved = await ref.read(themePreferenceStoreProvider).read();
    // Якщо користувач уже встиг перемкнути тему — не перезаписуємо.
    if (saved != null && !_changed && ref.mounted) state = saved;
  }

  void set(ThemeMode mode) {
    _changed = true;
    state = mode;
    ref.read(themePreferenceStoreProvider).write(mode);
  }
}
