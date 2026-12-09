import 'package:flutter/material.dart';

/// Примітиви палітри — колекція змінних `Primitives` у Figma (Style Guide).
///
/// У віджетах їх не використовують напряму: лише через семантичні
/// [AppColors]. Виняток — нові семантичні токени, які додаються тут же.
abstract final class Palette {
  static const blue50 = Color(0xFFEDF6FF);
  static const blue100 = Color(0xFFD0EAFF);
  static const blue200 = Color(0xFFB0D6FF);
  static const blue300 = Color(0xFF82B9FF);
  static const blue400 = Color(0xFF4A96FF);
  static const blue500 = Color(0xFF147FFF);
  static const blue600 = Color(0xFF005EE3);
  static const blue700 = Color(0xFF004CBB);
  static const blue800 = Color(0xFF003A8C);
  static const blue900 = Color(0xFF002860);
  static const blue950 = Color(0xFF052047);

  static const neutral0 = Color(0xFFFFFFFF);
  static const neutral50 = Color(0xFFFAFAFA);
  static const neutral100 = Color(0xFFF5F5F5);
  static const neutral200 = Color(0xFFE5E5E5);
  static const neutral300 = Color(0xFFD4D4D4);
  static const neutral400 = Color(0xFFA1A1A1);
  static const neutral500 = Color(0xFF737373);
  static const neutral600 = Color(0xFF525252);
  static const neutral700 = Color(0xFF404040);
  static const neutral800 = Color(0xFF262626);
  static const neutral900 = Color(0xFF171717);
  static const neutral950 = Color(0xFF0A0A0A);

  static const red400 = Color(0xFFFF6467);
  static const red600 = Color(0xFFE7000B);
  static const green400 = Color(0xFF44C166);
  static const green600 = Color(0xFF1AA44A);
  static const amber400 = Color(0xFFFCB442);
  static const amber500 = Color(0xFFF49F1E);
  static const teal600 = Color(0xFF307480);

  /// Фон splash у світлій темі — як `@color/splash_background` нативного
  /// splash Android 12+, щоб перехід у Flutter не блимав.
  static const brandSplash = Color(0xFF1568D8);

  static const white10 = Color(0x1AFFFFFF);
  static const white15 = Color(0x26FFFFFF);
}

/// Семантичні кольори — колекція змінних `Color` (режими Light / Dark).
///
/// Доступ у віджетах: `context.colors.primary` (див. `app_theme.dart`).
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.foreground,
    required this.card,
    required this.cardForeground,
    required this.surfaceSubtle,
    required this.primary,
    required this.primaryForeground,
    required this.primaryLight,
    required this.secondary,
    required this.secondaryForeground,
    required this.muted,
    required this.mutedForeground,
    required this.border,
    required this.input,
    required this.ring,
    required this.destructive,
    required this.success,
    required this.warning,
    required this.teal,
  });

  final Color background;
  final Color foreground;
  final Color card;
  final Color cardForeground;
  final Color surfaceSubtle;
  final Color primary;
  final Color primaryForeground;
  final Color primaryLight;
  final Color secondary;
  final Color secondaryForeground;
  final Color muted;
  final Color mutedForeground;
  final Color border;
  final Color input;
  final Color ring;
  final Color destructive;
  final Color success;
  final Color warning;

  /// `teal/600` — бейдж «Лабораторна» (`LessonTypeBadge`), однаковий в обох
  /// темах, щоб не зливатися з бурштиновими бейджами змін.
  final Color teal;

  static const light = AppColors(
    background: Palette.neutral0,
    foreground: Palette.neutral950,
    card: Palette.neutral0,
    cardForeground: Palette.neutral950,
    surfaceSubtle: Palette.neutral50,
    primary: Palette.blue600,
    primaryForeground: Palette.neutral0,
    primaryLight: Palette.blue100,
    secondary: Palette.neutral100,
    secondaryForeground: Palette.neutral900,
    muted: Palette.neutral100,
    mutedForeground: Palette.neutral500,
    border: Palette.neutral200,
    input: Palette.neutral200,
    ring: Palette.blue600,
    destructive: Palette.red600,
    success: Palette.green600,
    warning: Palette.amber500,
    teal: Palette.teal600,
  );

  static const dark = AppColors(
    background: Palette.neutral950,
    foreground: Palette.neutral50,
    card: Palette.neutral900,
    cardForeground: Palette.neutral50,
    surfaceSubtle: Palette.neutral900,
    primary: Palette.blue500,
    primaryForeground: Palette.neutral0,
    primaryLight: Palette.blue950,
    secondary: Palette.neutral800,
    secondaryForeground: Palette.neutral50,
    muted: Palette.neutral800,
    mutedForeground: Palette.neutral400,
    border: Palette.white10,
    input: Palette.white15,
    ring: Palette.blue500,
    destructive: Palette.red400,
    success: Palette.green400,
    warning: Palette.amber400,
    teal: Palette.teal600,
  );

  @override
  AppColors copyWith({
    Color? background,
    Color? foreground,
    Color? card,
    Color? cardForeground,
    Color? surfaceSubtle,
    Color? primary,
    Color? primaryForeground,
    Color? primaryLight,
    Color? secondary,
    Color? secondaryForeground,
    Color? muted,
    Color? mutedForeground,
    Color? border,
    Color? input,
    Color? ring,
    Color? destructive,
    Color? success,
    Color? warning,
    Color? teal,
  }) {
    return AppColors(
      background: background ?? this.background,
      foreground: foreground ?? this.foreground,
      card: card ?? this.card,
      cardForeground: cardForeground ?? this.cardForeground,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      primary: primary ?? this.primary,
      primaryForeground: primaryForeground ?? this.primaryForeground,
      primaryLight: primaryLight ?? this.primaryLight,
      secondary: secondary ?? this.secondary,
      secondaryForeground: secondaryForeground ?? this.secondaryForeground,
      muted: muted ?? this.muted,
      mutedForeground: mutedForeground ?? this.mutedForeground,
      border: border ?? this.border,
      input: input ?? this.input,
      ring: ring ?? this.ring,
      destructive: destructive ?? this.destructive,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      teal: teal ?? this.teal,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      background: l(background, other.background),
      foreground: l(foreground, other.foreground),
      card: l(card, other.card),
      cardForeground: l(cardForeground, other.cardForeground),
      surfaceSubtle: l(surfaceSubtle, other.surfaceSubtle),
      primary: l(primary, other.primary),
      primaryForeground: l(primaryForeground, other.primaryForeground),
      primaryLight: l(primaryLight, other.primaryLight),
      secondary: l(secondary, other.secondary),
      secondaryForeground: l(secondaryForeground, other.secondaryForeground),
      muted: l(muted, other.muted),
      mutedForeground: l(mutedForeground, other.mutedForeground),
      border: l(border, other.border),
      input: l(input, other.input),
      ring: l(ring, other.ring),
      destructive: l(destructive, other.destructive),
      success: l(success, other.success),
      warning: l(warning, other.warning),
      teal: l(teal, other.teal),
    );
  }
}
