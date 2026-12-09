import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mobile_mykpefk/app/router.dart';
import 'package:mobile_mykpefk/app/routes.dart';
import 'package:mobile_mykpefk/features/classrooms/application/classrooms_providers.dart';
import 'package:mobile_mykpefk/features/classrooms/data/classrooms_repository.dart';
import 'package:mobile_mykpefk/features/classrooms/presentation/classroom_photo.dart';

import '../../support/fakes.dart';
import '../../support/pump.dart';

void main() {
  setUpAll(() => initializeDateFormatting('uk'));

  test('провайдер фото: байти через репозиторій, кеш за fileId', () async {
    final repo = FakeClassroomsRepository();
    final container = ProviderContainer(
      overrides: [classroomsRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    final sub = container.listen(classroomPhotoProvider('f1'), (_, _) {});
    final bytes = await container.read(classroomPhotoProvider('f1').future);
    expect(bytes, testPngBytes);
    sub.close();
    // Після відписки байти лишаються в кеші — повторного запиту немає.
    await container.read(classroomPhotoProvider('f1').future);
    expect(repo.photoCalls, ['f1']);
  });

  test('помилка проксі не кешується', () async {
    final repo = FakeClassroomsRepository(brokenPhotos: {'bad'});
    final container = ProviderContainer(
      overrides: [classroomsRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    final sub = container.listen(classroomPhotoProvider('bad'), (_, _) {});
    addTearDown(sub.close);
    await expectLater(
      container.read(classroomPhotoProvider('bad').future),
      throwsA(anything),
    );
    container.invalidate(classroomPhotoProvider('bad'));
    await expectLater(
      container.read(classroomPhotoProvider('bad').future),
      throwsA(anything),
    );
    expect(repo.photoCalls, ['bad', 'bad']);
  });

  testWidgets('список: мініатюра; картка: галерея й повноекранний перегляд', (
    tester,
  ) async {
    final repo = FakeClassroomsRepository(brokenPhotos: {'f2'});
    await pumpRoutes(
      tester,
      routes: [mainShellRoute(), ...officeRoutes()],
      initial: Routes.classrooms,
      overrides: fakeOverrides(user: testAdmin, classrooms: repo),
    );
    // Мініатюра лише в кабінету з фото (перше за `order` — f1).
    expect(find.byType(ClassroomThumbnail), findsOneWidget);
    expect(repo.photoCalls, ['f1']);
    expect(find.byType(Image), findsOneWidget);

    await tester.tap(find.text('Ауд. 305 · Лабораторія програмування'));
    await tester.pumpAndSettle();
    expect(find.byType(ClassroomGallery), findsOneWidget);
    // f1 уже в кеші — не запитується вдруге.
    expect(repo.photoCalls.where((id) => id == 'f1'), hasLength(1));

    // Гортання до другого фото: проксі відповів помилкою — іконка.
    await tester.drag(find.byType(PageView), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(repo.photoCalls, contains('f2'));
    expect(find.byIcon(LucideIcons.imageOff), findsOneWidget);

    // Натискання — повноекранний перегляд з лічильником.
    await tester.tap(find.byType(PageView));
    await tester.pumpAndSettle();
    expect(find.byType(ClassroomPhotoViewer), findsOneWidget);
    expect(find.text('Фото 2 з 2'), findsOneWidget);
    await tester.drag(find.byType(PageView).last, const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(find.text('Фото 1 з 2'), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsWidgets);

    await tester.tap(find.bySemanticsLabel('Назад').last);
    await tester.pumpAndSettle();
    expect(find.byType(ClassroomPhotoViewer), findsNothing);
    expect(find.byType(ClassroomGallery), findsOneWidget);
  });
}
