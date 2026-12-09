/// Перевірки полів форм авторизації. Повертають текст помилки або `null`.
///
/// Правила збігаються з DTO бекенду, щоб помилку було видно ще до запиту.
abstract final class AuthValidators {
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static String? email(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'Введіть email';
    if (!_email.hasMatch(v)) return 'Некоректний формат email';
    return null;
  }

  /// Пароль для входу (`LoginDto`: мінімум 6 символів).
  static String? loginPassword(String value) {
    if (value.isEmpty) return 'Пароль не може бути порожнім';
    if (value.length < 6) return 'Пароль містить щонайменше 6 символів';
    return null;
  }

  /// Новий пароль (`RegisterStudentDto`): ≥ 8 символів, великі й малі
  /// літери та цифри. Те саме правило — для скидання пароля.
  static String? newPassword(String value) {
    if (value.isEmpty) return 'Придумайте пароль';
    if (value.length < 8) return 'Мінімум 8 символів';
    if (!RegExp(r'[a-z]').hasMatch(value) ||
        !RegExp(r'[A-Z]').hasMatch(value) ||
        !RegExp(r'\d').hasMatch(value)) {
      return 'Потрібні великі й малі латинські літери та цифри';
    }
    return null;
  }

  static String? rnokpp(String value) {
    if (!RegExp(r'^\d{10}$').hasMatch(value)) {
      return 'РНОКПП — 10 цифр';
    }
    return null;
  }

  static String? required(String value, String message) =>
      value.trim().isEmpty ? message : null;
}
