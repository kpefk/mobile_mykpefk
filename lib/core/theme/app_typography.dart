import 'package:flutter/material.dart';

/// Текстові стилі з Figma (Style Guide → Text styles).
///
/// Стилі без кольору: колір задає місце використання
/// (`AppText.body.copyWith(color: context.colors.mutedForeground)`).
abstract final class AppText {
  static const sans = 'IBM Plex Sans';
  static const mono = 'Fira Code';

  static TextStyle _sans(
    double size,
    double lineHeight,
    FontWeight weight, {
    double letterSpacing = 0,
  }) => TextStyle(
    fontFamily: sans,
    fontSize: size,
    height: lineHeight / size,
    fontWeight: weight,
    letterSpacing: letterSpacing,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static TextStyle _mono(
    double size,
    double lineHeight, {
    double letterSpacing = 0,
  }) => TextStyle(
    fontFamily: mono,
    fontSize: size,
    height: lineHeight / size,
    fontWeight: FontWeight.w500,
    letterSpacing: letterSpacing,
    leadingDistribution: TextLeadingDistribution.even,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static final display = _sans(32, 40, FontWeight.w700, letterSpacing: -0.5);
  static final h1 = _sans(24, 32, FontWeight.w700, letterSpacing: -0.25);
  static final h2 = _sans(20, 28, FontWeight.w600);
  static final h3 = _sans(17, 24, FontWeight.w600);
  static final bodyLarge = _sans(16, 24, FontWeight.w400);
  static final body = _sans(14, 20, FontWeight.w400);
  static final bodyMedium = _sans(14, 20, FontWeight.w500);
  static final labelButton = _sans(15, 20, FontWeight.w600);
  static final labelField = _sans(14, 20, FontWeight.w500);
  static final labelTab = _sans(11, 14, FontWeight.w500);
  static final caption = _sans(12, 16, FontWeight.w400);
  static final overline = _sans(11, 16, FontWeight.w500, letterSpacing: 1.2);

  static final monoOtp = _mono(20, 28, letterSpacing: 6);
  static final monoStat = _mono(24, 32);
  static final monoValue = _mono(16, 24);
}
