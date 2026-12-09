import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_mykpefk/app/router.dart';
import 'package:mobile_mykpefk/app/routes.dart';
import 'package:mobile_mykpefk/core/theme/app_theme.dart';
import 'package:mobile_mykpefk/core/widgets/app_switch.dart';
import 'package:mobile_mykpefk/core/widgets/change_banner.dart';
import 'package:mobile_mykpefk/core/widgets/notification_item.dart';
import 'package:mobile_mykpefk/features/notifications/presentation/notification_settings_screen.dart';
import 'package:mobile_mykpefk/features/notifications/presentation/notifications_screen.dart';
import 'package:mobile_mykpefk/features/schedule/presentation/change_details_sheet.dart';

import '../support/fakes.dart';

void main() {
  setUpAll(() => initializeDateFormatting('uk'));

  Future<GoRouter> pump(
    WidgetTester tester, {
    required String initial,
    List<Override>? overrides,
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: initial,
      routes: [
        mainShellRoute(),
        GoRoute(
          path: Routes.notifications,
          builder: (context, state) => const NotificationsScreen(),
        ),
        GoRoute(
          path: Routes.notificationSettings,
          builder: (context, state) => const NotificationSettingsScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides ?? fakeOverrides(),
        child: MaterialApp.router(
          theme: AppTheme.light,
          locale: const Locale('uk', 'UA'),
          supportedLocales: const [Locale('uk', 'UA')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('дзвіночок із бейджем веде до центру сповіщень', (tester) async {
    final router = await pump(tester, initial: Routes.home);
    expect(find.bySemanticsLabel('Сповіщення, непрочитаних: 3'), findsOneWidget);
    // Банер змін на головній.
    expect(find.widgetWithText(ChangeBanner, 'Зміни в розкладі на сьогодні'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Сповіщення, непрочитаних: 3'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, Routes.notifications);
    expect(find.text('3 непрочитані'), findsOneWidget);
    expect(find.text('СЬОГОДНІ'), findsOneWidget);
    expect(find.byType(NotificationItem), findsWidgets);
  });

  testWidgets('натискання: прочитано й перехід до заняття з деталями', (
    tester,
  ) async {
    final router = await pump(tester, initial: Routes.notifications);
    await tester.tap(find.text('Інша аудиторія · сьогодні, 2 пара'));
    await tester.pumpAndSettle();
    expect(router.state.uri.toString(), '/schedule?date=2026-12-08&entry=e2');
    // Шторка деталей зміни відкрилась сама.
    expect(find.byType(ChangeDetailsSheet), findsOneWidget);
    expect(find.text('Зрозуміло'), findsOneWidget);
    await tester.tap(find.text('Зрозуміло'));
    await tester.pumpAndSettle();
    expect(find.byType(ChangeDetailsSheet), findsNothing);
  });

  testWidgets('«Прочитати всі» і фільтр категорії', (tester) async {
    await pump(tester, initial: Routes.notifications);
    await tester.tap(find.text('Прочитати всі'));
    await tester.pumpAndSettle();
    expect(find.text('Усі прочитані'), findsOneWidget);

    await tester.ensureVisible(find.text('Опитування'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Опитування'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationItem), findsOneWidget);
    expect(find.text('Нове опитування'), findsOneWidget);
  });

  testWidgets('сервер без сповіщень — зрозуміле повідомлення', (tester) async {
    await pump(
      tester,
      initial: Routes.notifications,
      overrides: fakeOverrides(
        notifications: FakeNotificationsRepository(unavailable: true),
      ),
    );
    expect(find.text('Сповіщення недоступні'), findsOneWidget);
    expect(find.textContaining('сервер ще не оновлено'), findsOneWidget);
  });

  testWidgets('налаштування: безпека заблокована, перемикач зберігається', (
    tester,
  ) async {
    final repo = FakeNotificationsRepository();
    await pump(
      tester,
      initial: Routes.notificationSettings,
      overrides: fakeOverrides(notifications: repo),
    );
    expect(find.text('Зміни в розкладі'), findsOneWidget);
    final switches = tester.widgetList<AppSwitch>(find.byType(AppSwitch)).toList();
    expect(switches.where((s) => s.locked), hasLength(1));

    await tester.tap(find.text('Зміни в розкладі'));
    await tester.pumpAndSettle();
    expect((await repo.preferences()).schedule, isFalse);

    // Тап по безпеці нічого не змінює.
    await tester.ensureVisible(find.text('Безпека акаунта'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Безпека акаунта'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('розклад: крапки днів, банер і шторка змін', (tester) async {
    await pump(tester, initial: Routes.schedule);
    expect(find.text('2 зміни на цей день'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('є зміни')), findsOneWidget);

    await tester.ensureVisible(find.text('Англійська мова'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Англійська мова'));
    await tester.pumpAndSettle();
    expect(find.byType(ChangeDetailsSheet), findsOneWidget);
    expect(find.text('Хвороба викладача'), findsWidgets);
  });

  testWidgets('викладач: шторка заміни з переходом у журнал', (tester) async {
    await pump(
      tester,
      initial: Routes.schedule,
      overrides: fakeOverrides(user: testTeacher),
    );
    expect(find.text('Ви на заміні в цей день'), findsOneWidget);
    await tester.ensureVisible(find.text('Група КН-22'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Група КН-22'));
    await tester.pumpAndSettle();
    expect(find.text('Вас призначено на заміну'), findsOneWidget);
    expect(find.text('Відкрити журнал заняття'), findsOneWidget);
  });
}
