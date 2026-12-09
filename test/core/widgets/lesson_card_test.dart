import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mykpefk/core/theme/app_theme.dart';
import 'package:mobile_mykpefk/core/widgets/change_badge.dart';
import 'package:mobile_mykpefk/core/widgets/lesson_card.dart';
import 'package:mobile_mykpefk/core/widgets/lesson_type_badge.dart';

void main() {
  Future<void> pump(WidgetTester tester, LessonCard card, {bool dark = false}) {
    return tester.pumpWidget(
      MaterialApp(
        theme: dark ? AppTheme.dark : AppTheme.light,
        home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: card)),
      ),
    );
  }

  LessonCard card(LessonCardState state, {ChangeBadgeType? change, String? note}) =>
      LessonCard(
        state: state,
        slotLabel: '2 пара',
        start: '10:00',
        end: '11:20',
        subject: 'Програмування',
        typeLabel: 'Лабораторна',
        typeTone: LessonTypeTone.lab,
        room: 'Ауд. 305',
        teacher: 'Мельник А. С.',
        changeType: change,
        note: note,
      );

  BoxDecoration decorationOf(WidgetTester tester) {
    final box = tester.widget<Container>(
      find
          .descendant(of: find.byType(LessonCard), matching: find.byType(Container))
          .first,
    );
    return box.decoration! as BoxDecoration;
  }

  testWidgets('Default: рамка border, без бейджа зміни й примітки', (tester) async {
    await pump(tester, card(LessonCardState.normal, note: 'не показується'));
    expect(find.text('Програмування'), findsOneWidget);
    expect(find.text('Лабораторна'), findsOneWidget);
    expect(find.text('Ауд. 305'), findsOneWidget);
    expect(find.text('Мельник А. С.'), findsOneWidget);
    expect(find.byType(ChangeBadge), findsNothing);
    expect(find.text('не показується'), findsNothing);
    final border = decorationOf(tester).border! as Border;
    expect(border.top.color, AppColors.light.border);
    expect(border.top.width, 1);
  });

  testWidgets('Now: рамка й час початку primary', (tester) async {
    await pump(tester, card(LessonCardState.now));
    final border = decorationOf(tester).border! as Border;
    expect(border.top.color, AppColors.light.primary);
    expect(border.top.width, 1.5);
    final start = tester.widget<Text>(find.text('10:00'));
    expect(start.style!.color, AppColors.light.primary);
  });

  testWidgets('Changed: бейдж зміни й примітка, рамка warning', (tester) async {
    await pump(
      tester,
      card(
        LessonCardState.changed,
        change: ChangeBadgeType.room,
        note: 'ауд. 214 → ауд. 305',
      ),
    );
    expect(find.text('Інша аудиторія'), findsOneWidget);
    expect(find.text('ауд. 214 → ауд. 305'), findsOneWidget);
    final border = decorationOf(tester).border! as Border;
    expect(border.top.color, AppColors.light.warning);
  });

  testWidgets('Cancelled: бейдж «Скасовано», фон surface-subtle', (tester) async {
    await pump(
      tester,
      card(LessonCardState.cancelled, note: 'Хвороба викладача'),
      dark: true,
    );
    expect(find.text('Скасовано'), findsOneWidget);
    expect(find.text('Хвороба викладача'), findsOneWidget);
    final deco = decorationOf(tester);
    expect(deco.color, AppColors.dark.surfaceSubtle);
    expect((deco.border! as Border).top.color, AppColors.dark.destructive);
    final subject = tester.widget<Text>(find.text('Програмування'));
    expect(subject.style!.color, AppColors.dark.mutedForeground);
    expect(tester.takeException(), isNull);
  });
}
