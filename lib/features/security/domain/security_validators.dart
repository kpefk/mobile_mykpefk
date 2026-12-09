import '../../auth/presentation/validators.dart';

/// Перевірки форм «Безпеки». Правила — з DTO бекенду:
/// `ChangePasswordDto` (новий пароль ≥ 8 символів, повтор збігається),
/// `RequestEmailChangeDto` (коректний email і поточний пароль).
abstract final class SecurityValidators {
  static String? currentPassword(String value) =>
      value.isEmpty ? 'Введіть поточний пароль' : null;

  static String? newPassword(String value, {required String current}) {
    if (value.isEmpty) return 'Придумайте новий пароль';
    if (value.length < 8) return 'Мінімум 8 символів';
    if (value == current) return 'Новий пароль має відрізнятися від поточного';
    return null;
  }

  static String? repeat(String value, String password) =>
      value != password ? 'Паролі не збігаються' : null;

  static String? newEmail(String value, {String? current}) {
    final error = AuthValidators.email(value);
    if (error != null) return error;
    if (current != null &&
        value.trim().toLowerCase() == current.trim().toLowerCase()) {
      return 'Це ваша поточна адреса';
    }
    return null;
  }

  /// Код автентифікатора — 6 цифр.
  static String? totpCode(String value) =>
      RegExp(r'^\d{6}$').hasMatch(value) ? null : 'Введіть 6 цифр коду';
}
