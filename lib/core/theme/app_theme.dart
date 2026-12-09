import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_dimensions.dart';
import 'app_typography.dart';

export 'app_colors.dart';
export 'app_dimensions.dart';
export 'app_typography.dart';

/// Тема застосунку. Власні віджети (`core/widgets`) беруть кольори з
/// [AppColors]; [ColorScheme] заповнений для стандартних віджетів Material
/// (діалоги, індикатори, виділення тексту), щоб вони не випадали зі стилю.
abstract final class AppTheme {
  static ThemeData get light => _build(AppColors.light, Brightness.light);
  static ThemeData get dark => _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.primaryForeground,
      primaryContainer: c.primaryLight,
      onPrimaryContainer: c.primary,
      secondary: c.secondary,
      onSecondary: c.secondaryForeground,
      error: c.destructive,
      onError: c.primaryForeground,
      surface: c.background,
      onSurface: c.foreground,
      onSurfaceVariant: c.mutedForeground,
      surfaceContainerHighest: c.muted,
      outline: c.input,
      outlineVariant: c.border,
    );

    final textTheme = TextTheme(
      displaySmall: AppText.display,
      headlineSmall: AppText.h1,
      titleLarge: AppText.h2,
      titleMedium: AppText.h3,
      bodyLarge: AppText.bodyLarge,
      bodyMedium: AppText.body,
      bodySmall: AppText.caption,
      labelLarge: AppText.labelButton,
      labelMedium: AppText.labelField,
      labelSmall: AppText.labelTab,
    ).apply(bodyColor: c.foreground, displayColor: c.foreground);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: AppText.sans,
      textTheme: textTheme,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      dividerColor: c.border,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      extensions: [c],
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.primary,
        selectionColor: c.primary.withValues(alpha: 0.25),
        selectionHandleColor: c.primary,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.primary),
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.foreground,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.foreground,
        contentTextStyle: AppText.body.copyWith(color: c.background),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
    );
  }
}

extension AppThemeContext on BuildContext {
  /// Семантичні кольори поточної теми.
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
