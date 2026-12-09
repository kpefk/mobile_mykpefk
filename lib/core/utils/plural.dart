/// Українська множина: `plural(2, 'пара', 'пари', 'пар')` → `пари`.
String plural(int n, String one, String few, String many) {
  final mod10 = n % 10;
  final mod100 = n % 100;
  if (mod10 == 1 && mod100 != 11) return one;
  if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) return few;
  return many;
}

/// `3 пари`, `5 пар`.
String pluralCount(int n, String one, String few, String many) =>
    '$n ${plural(n, one, few, many)}';
