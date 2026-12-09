import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Поточний час. Підміняється в тестах, щоб «сьогодні» й «зараз» (наступна
/// пара, стан `Now` картки заняття) були передбачуваними.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
