import 'package:flutter/material.dart';

/// Відступи — `Dimensions/space/*` у Figma. База 4 px.
abstract final class AppSpace {
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
  static const double s10 = 40;
  static const double s12 = 48;

  /// Горизонтальні поля екрана.
  static const double screen = s4;

  /// Мінімальна область натискання.
  static const double tapTarget = 44;
}

/// Радіуси — `Dimensions/radius/*` у Figma.
abstract final class AppRadius {
  /// Чипи, чекбокси.
  static const double sm = 6;

  /// Бейджі.
  static const double md = 8;

  /// Кнопки й поля.
  static const double lg = 10;

  /// Картки.
  static const double xl = 14;

  /// Шторки.
  static const double x2l = 18;
  static const double x3l = 22;
  static const double full = 999;
}

/// Тіні — стилі ефектів `Shadow/*` і `Focus/Ring` у Figma.
abstract final class AppShadows {
  static const sm = [
    BoxShadow(color: Color(0x0D000000), offset: Offset(0, 1), blurRadius: 2),
  ];

  static const md = [
    BoxShadow(
      color: Color(0x14000000),
      offset: Offset(0, 4),
      blurRadius: 12,
      spreadRadius: -2,
    ),
    BoxShadow(
      color: Color(0x0A000000),
      offset: Offset(0, 2),
      blurRadius: 4,
      spreadRadius: -2,
    ),
  ];

  /// Кільце фокуса: 3 px кольору [color] з прозорістю 25 %.
  static List<BoxShadow> focusRing(Color color) => [
    BoxShadow(color: color.withValues(alpha: 0.25), spreadRadius: 3),
  ];
}
