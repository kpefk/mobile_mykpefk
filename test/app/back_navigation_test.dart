import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_mykpefk/app/router.dart';
import 'package:mobile_mykpefk/app/routes.dart';
import 'package:mobile_mykpefk/core/theme/app_theme.dart';
import 'package:mobile_mykpefk/features/attendance/presentation/attendance_screen.dart';

import '../support/fakes.dart';

/// Системна кнопка «назад» (Android): застосунок не має закриватися
/// випадково — лише другим натисканням на головній.
void main() {
  setUpAll(() => initializeDateFormatting('uk'));

  late List<String> systemCalls;

  setUp(() {
    systemCalls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          systemCalls.add(call.method);
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  bool exited() => systemCalls.contains('SystemNavigator.pop');

  Future<GoRouter> pumpApp(WidgetTester tester, String initial) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: initial,
      routes: [
        mainShellRoute(),
        GoRoute(
          path: Routes.attendance,
          builder: (context, state) => const AttendanceScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: fakeOverrides(),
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

  Future<void> pressBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  String location(GoRouter router) =>
      router.routerDelegate.currentConfiguration.uri.path;

  testWidgets('з іншої вкладки — на головну, без виходу', (tester) async {
    final router = await pumpApp(tester, Routes.schedule);

    await pressBack(tester);

    expect(location(router), Routes.home);
    expect(exited(), isFalse);
  });

  testWidgets('на головній — вихід лише другим натисканням', (tester) async {
    await pumpApp(tester, Routes.home);

    await pressBack(tester);
    expect(exited(), isFalse);
    expect(find.text('Натисніть «назад» ще раз, щоб вийти'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(exited(), isTrue);
  });

  testWidgets('екран над вкладкою закривається звичайно', (tester) async {
    final router = await pumpApp(tester, Routes.home);
    router.push(Routes.attendance);
    await tester.pumpAndSettle();
    expect(find.byType(AttendanceScreen), findsOneWidget);

    await pressBack(tester);

    expect(find.byType(AttendanceScreen), findsNothing);
    expect(location(router), Routes.home);
    expect(exited(), isFalse);
  });

  testWidgets('екран без попереднього (напр. з push) — на головну', (
    tester,
  ) async {
    final router = await pumpApp(tester, Routes.attendance);
    expect(find.byType(AttendanceScreen), findsOneWidget);

    await pressBack(tester);

    expect(location(router), Routes.home);
    expect(exited(), isFalse);
  });
}
