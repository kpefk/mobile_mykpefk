import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mykpefk/features/group/domain/group.dart';
import 'package:mobile_mykpefk/features/group/presentation/group_screen.dart';

import '../../support/teacher_fixtures.dart';

void main() {
  final group = MyGroup.fromJson(Map<String, dynamic>.from(myGroupsJson.first as Map));
  final students = [
    for (final s in groupStudentsJson['students'] as List)
      GroupStudent.fromJson(Map<String, dynamic>.from(s as Map)),
  ];
  final attendance = GroupAttendance.fromJson(groupAttendanceJson);

  test('розбирає my-groups, students і attendance', () {
    expect(group.name, 'КН-21');
    expect(group.access, GroupAccess.curator);
    expect(group.studentCount, 24);
    expect(group.sessions, 42);
    expect(group.attendance!.percent, 91);
    expect(groupSubtitle(group), 'Куратор · 2 курс · 24 студенти');

    expect(students.map((s) => s.fullName), [
      'Бондаренко Марія',
      'Захарчук Богдан',
      'Кравчук Софія',
    ]);

    expect(attendance.totals.percent, 82);
    expect(attendance.students['st-2']!.atRisk, isTrue);
    expect(attendance.subjects.last.counts.percent, 72);
  });

  test('рядки студентів: відвідуваність і пошук', () {
    final rows = GroupStudentRow.build(students, attendance);
    expect(rows[0].attendance!.percent, 98);
    expect(rows[2].attendance, isNull);
    expect(studentMeta(rows[1].attendance), 'Пропусків: 18 · запізнень: 2 · ризик');
    expect(studentMeta(rows[2].attendance), 'Відміток ще немає');

    final found = GroupStudentRow.build(students, attendance, query: 'КРАВ');
    expect(found.single.student.id, 'st-3');
  });
}
