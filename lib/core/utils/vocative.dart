/// Кличний відмінок імені для привітання («Вітаємо, Олено!»).
///
/// Спрощені правила для поширених українських імен; якщо закінчення
/// незвичне — повертає ім'я без змін (краще називний, ніж помилкова форма).
String vocativeName(String name) {
  final n = name.trim();
  if (n.length < 3) return n;
  final lower = n.toLowerCase();
  String swap(int cut, String suffix) =>
      n.substring(0, n.length - cut) + suffix;

  if (lower.endsWith('ія')) return swap(1, 'є'); // Марія → Маріє
  if (lower.endsWith('ля')) return swap(1, 'е'); // Наталя → Натале
  if (lower.endsWith('а')) {
    return swap(1, 'о'); // Олена → Олено, Микола → Миколо
  }
  if (lower.endsWith('й')) return swap(1, 'ю'); // Андрій → Андрію
  if (lower.endsWith('ь')) return swap(1, 'ю'); // Василь → Василю
  if (lower.endsWith('ро') || lower.endsWith('ло')) {
    return swap(1, 'е'); // Петро → Петре, Павло → Павле
  }
  if (lower.endsWith('г')) return swap(1, 'же'); // Олег → Олеже
  if (lower.endsWith('к')) return swap(1, 'че'); // Марк → Марче
  if (RegExp(r'[бвдзлмнпрстфцш]$').hasMatch(lower)) {
    return '$nе'; // Іван → Іване, Олександр → Олександре
  }
  return n;
}
