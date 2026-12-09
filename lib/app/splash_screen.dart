import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exception.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/app_button.dart';
import '../features/auth/application/session_controller.dart';

/// Показується, поки перевіряється збережена сесія.
///
/// Продовжує нативний splash Android 12+ без стрибка: той самий фон
/// (`@color/splash_background` / #0A0A0A), той самий білий герб
/// (`splash_icon`, полотно 288 dp) точно в центрі вікна. Індикатор і
/// повідомлення про помилку з'являються під гербом, не зсуваючи його.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  /// Розмір полотна іконки системного splash Android 12+ (без фону іконки).
  static const _iconCanvas = 288.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final background = dark ? Palette.neutral950 : Palette.brandSplash;
    final session = ref.watch(sessionProvider);
    final error = session.hasError && !session.isLoading ? session.error : null;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: background,
      ),
      child: Scaffold(
        backgroundColor: background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Центр усього вікна, як у системного splash (без SafeArea).
            Center(
              child: Image.asset(
                'assets/splash/android12-icon.png',
                width: _iconCanvas,
                height: _iconCanvas,
                semanticLabel: 'Герб КПЕФК',
              ),
            ),
            // Під гербом: його видима частина ~134 dp заввишки.
            Align(
              alignment: Alignment.center,
              child: Padding(
                padding: const EdgeInsets.only(top: 134 + AppSpace.s10 * 2),
                child: error == null
                    ? const SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.s8,
                        ),
                        child: Text(
                          error is ApiException
                              ? error.message
                              : 'Не вдалося перевірити сесію.',
                          textAlign: TextAlign.center,
                          style: AppText.body.copyWith(
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
              ),
            ),
            if (error != null)
              SafeArea(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.screen),
                    child: AppButton(
                      label: 'Спробувати ще раз',
                      variant: AppButtonVariant.secondary,
                      onPressed: () =>
                          ref.read(sessionProvider.notifier).refresh(),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
