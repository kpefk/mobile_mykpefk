import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mykpefk/core/api/api_exception.dart';
import 'package:mobile_mykpefk/features/journal/application/journal_controller.dart';
import 'package:mobile_mykpefk/features/journal/domain/lesson_session.dart';

import '../../support/fakes.dart';

void main() {
  final key = JournalKey('22222222-2222-4222-8222-222222222222', DateTime(2026, 12, 8));

  Future<(ProviderContainer, FakeJournalSessionRepository)> setUpContainer({
    Object? saveError,
  }) async {
    final repo = FakeJournalSessionRepository(saveError: saveError);
    final container = ProviderContainer(
      overrides: fakeOverrides(user: testTeacher, journal: repo),
    );
    addTearDown(container.dispose);
    // autoDispose-провайдер тримаємо підпискою.
    container.listen(journalControllerProvider(key), (_, _) {});
    await container.read(journalControllerProvider(key).future);
    return (container, repo);
  }

  test('відкриває сесію й зберігає зміни', () async {
    final (c, repo) = await setUpContainer();
    final ctrl = c.read(journalControllerProvider(key).notifier);
    expect(repo.opened, 1);

    ctrl.setStatus('st-2', AttendanceStatus.late);
    ctrl.setTopic('Тема 5. Масиви та цикли');
    expect(c.read(journalControllerProvider(key)).value!.draft.dirty, isTrue);

    final future = ctrl.save();
    // Оптимістично: одразу «збережено», іде збереження.
    final during = c.read(journalControllerProvider(key)).value!;
    expect(during.saving, isTrue);
    expect(during.draft.dirty, isFalse);

    expect(await future, isTrue);
    final after = c.read(journalControllerProvider(key)).value!;
    expect(after.saving, isFalse);
    expect(after.draft.dirty, isFalse);
    expect(after.draft.rows[1].status, AttendanceStatus.late);
    expect(after.draft.baseline.topic, 'Тема 5. Масиви та цикли');
    expect(repo.lastTopic, 'Тема 5. Масиви та цикли');
    expect((repo.lastRecords!['records'] as List)[1]['status'], 'LATE');
  });

  test('помилка збереження — відкат і чернетка лишається', () async {
    final (c, _) = await setUpContainer(
      saveError: const ApiException(
        'Поточна оцінка з цієї дисципліни — від 1 до 5 балів.',
        statusCode: 400,
      ),
    );
    final ctrl = c.read(journalControllerProvider(key).notifier);
    ctrl.setStatus('st-2', AttendanceStatus.present);

    expect(await ctrl.save(), isFalse);
    final s = c.read(journalControllerProvider(key)).value!;
    expect(s.saving, isFalse);
    expect(s.draft.dirty, isTrue);
    expect(s.draft.rows[1].status, AttendanceStatus.present);
    expect(s.draft.baseline.rows[1].status, AttendanceStatus.absent);
    expect((s.error! as ApiException).statusCode, 400);
  });

  test('без змін збереження нічого не надсилає', () async {
    final (c, repo) = await setUpContainer();
    expect(await c.read(journalControllerProvider(key).notifier).save(), isTrue);
    expect(repo.lastRecords, isNull);
  });

  test('ключ журналу порівнюється за записом розкладу й днем', () {
    expect(JournalKey('a', DateTime(2026, 12, 8, 10)), JournalKey('a', DateTime(2026, 12, 8)));
    expect(JournalKey('a', DateTime(2026, 12, 8)) == JournalKey('a', DateTime(2026, 12, 9)), isFalse);
  });
}
