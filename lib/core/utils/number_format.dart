import 'package:intl/intl.dart';

/// `1284` → `1 284` (розділювач тисяч uk — нерозривний пробіл).
String formatCount(int n) => NumberFormat.decimalPattern('uk').format(n);
