import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mykpefk/core/theme/app_theme.dart';
import 'package:mobile_mykpefk/core/utils/link_opener.dart';
import 'package:mobile_mykpefk/features/classrooms/domain/classroom.dart';
import 'package:mobile_mykpefk/features/classrooms/presentation/classroom_screen.dart';

const _api = 'https://api.test';

void main() {
  group('Classroom.passportUri', () {
    test('збережене passportUrl — як у вебі', () {
      final c = Classroom.fromJson({
        'id': 'c',
        'number': '305',
        'passportGoogleFileId': 'p1',
        'passportUrl': 'https://drive.google.com/file/d/p1/view',
      });
      expect(c.hasPassport, isTrue);
      expect(
        c.passportUri(_api).toString(),
        'https://drive.google.com/file/d/p1/view',
      );
    });

    test('без passportUrl — публічний проксі бекенду', () {
      final c = Classroom.fromJson({
        'id': 'c',
        'number': '305',
        'passportGoogleFileId': 'p 1',
      });
      expect(c.passportUri(_api).toString(), '$_api/classrooms/passport/p%201');
    });

    test('некоректне passportUrl — теж проксі', () {
      final c = Classroom.fromJson({
        'id': 'c',
        'number': '305',
        'passportGoogleFileId': 'p1',
        'passportUrl': 'javascript:alert(1)',
      });
      expect(c.passportUri(_api).toString(), '$_api/classrooms/passport/p1');
    });

    test('паспорта немає', () {
      final c = Classroom.fromJson({'id': 'c', 'number': '305'});
      expect(c.hasPassport, isFalse);
      expect(c.passportUri(_api), isNull);
    });
  });

  group('кнопка «Відкрити паспорт (PDF)»', () {
    const room = Classroom(
      id: 'c',
      number: '305',
      name: 'Комп\'ютерний клас',
      passportFileId: 'p1',
    );

    Future<List<Uri>> pump(WidgetTester tester, {required bool result}) async {
      final opened = <Uri>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            linkOpenerProvider.overrideWithValue((uri) async {
              opened.add(uri);
              return result;
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: ClassroomPassportButton(classroom: room, apiUrl: _api),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Відкрити паспорт (PDF)'));
      await tester.pump();
      return opened;
    }

    testWidgets('відкриває посилання на паспорт', (tester) async {
      final opened = await pump(tester, result: true);
      expect(opened, [Uri.parse('$_api/classrooms/passport/p1')]);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('якщо нічим відкрити — підказка', (tester) async {
      await pump(tester, result: false);
      expect(
        find.textContaining('Не вдалося відкрити паспорт'),
        findsOneWidget,
      );
    });
  });
}
