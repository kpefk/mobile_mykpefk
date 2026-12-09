/// Змінні середовища, що передаються під час збірки через `--dart-define`.
///
/// ```
/// flutter run --dart-define=API_URL=http://10.0.2.2:4000 \
///             --dart-define=GOOGLE_SERVER_CLIENT_ID=<web client id>
/// ```
abstract final class Env {
  /// Базова адреса бекенду без `/` у кінці.
  static const apiUrl = String.fromEnvironment('API_URL');

  /// OAuth client ID **веб**-клієнта Google (той самий, що `GOOGLE_CLIENT_ID`
  /// у бекенді). Android без нього не видає ID-токен. Типово — Web-клієнт
  /// «My KPEFK» проєкту Google Cloud `my-kpefk` (client ID не секретний).
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '125921401312-r77bkg08q205tr9ruo6uu3gv46mnv572.apps.googleusercontent.com',
  );

  /// OAuth client ID iOS-клієнта Google. Можна не передавати, якщо він
  /// прописаний у `ios/Runner/Info.plist` як `GIDClientID`.
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );

  /// Debug-токен Firebase App Check для збірок, що встановлюються не з
  /// Google Play (там Play Integrity не працює). Токен має бути
  /// зареєстрований у консолі Firebase → App Check → Manage debug tokens.
  /// Порожній — використовується Play Integrity. **Секрет:** лише через
  /// `--dart-define-from-file=config/dev.local.json`, не в коді й не в git.
  static const appCheckDebugToken = String.fromEnvironment(
    'APP_CHECK_DEBUG_TOKEN',
  );

  /// Перевіряє обов'язкові змінні. Викликається один раз у `main()`, щоб
  /// збірка без `API_URL` падала одразу зі зрозумілим повідомленням.
  static void ensureValid() {
    if (apiUrl.isEmpty) {
      throw StateError(
        'API_URL не задано. Запускайте з --dart-define=API_URL=<адреса бекенду>.',
      );
    }
    if (apiUrl.endsWith('/')) {
      throw StateError('API_URL має бути без "/" у кінці: $apiUrl');
    }
  }
}
