import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mykpefk/features/classrooms/domain/classroom.dart';
import 'package:mobile_mykpefk/features/disciplines/domain/discipline_summary.dart';
import 'package:mobile_mykpefk/features/groups/domain/college_group.dart';
import 'package:mobile_mykpefk/features/schedule/domain/schedule.dart';
import 'package:mobile_mykpefk/features/students/domain/student_record.dart';
import 'package:mobile_mykpefk/features/teacher_load/domain/teacher_load.dart';
import 'package:mobile_mykpefk/features/timetable/domain/timetable.dart';

import '../../support/office_fixtures.dart';

void main() {
  group('розклад групи/викладача (ScheduleResponseDto)', () {
    test('розбір і впорядкування за днем і парою', () {
      final r = GroupTimetableResult.fromJson(groupScheduleJson());
      final t = r.timetable!;
      expect(t.shift, 1);
      expect(t.isDraft, isFalse);
      expect(t.hasSaturday, isFalse);
      final tue = t.on(2);
      expect([for (final e in tue) e.slotNumber], [1, 2, 3]);
      expect(tue[1].kind, LessonKind.lab);
      expect(tue[1].periodLabel, '1 підгр.');
      expect(tue[2].periodLabel, 'Непарні тижні');
      expect(tue[0].teacherName, 'Мельник А. С.');
      expect(tue[0].classroomNumber, '305');
      expect(t.on(4).single.classroomNumber, isNull);
    });

    test('розкладу немає → null і попередження', () {
      final r = GroupTimetableResult.fromJson({
        'hasWorkingCurriculum': false,
        'workingCurriculumId': null,
        'schedule': null,
        'warnings': ['Немає РНП'],
      });
      expect(r.timetable, isNull);
      expect(r.warnings, ['Немає РНП']);
      final draft = GroupTimetableResult.fromJson({
        ...groupScheduleJson(),
        'schedule': {...groupScheduleJson()['schedule'] as Map, 'status': 'DRAFT'},
      });
      expect(draft.timetable!.isDraft, isTrue);
    });

    test('розклад викладача має групу', () {
      final e = TimetableEntry.fromJson(teacherScheduleJson().first);
      expect(e.groupName, 'КН-21');
    });

    test('семестр групи для половини року й дзвінки', () {
      final g = TimetableGroup.fromJson(eligibleGroupsJson.first);
      expect(g.semesterFor(1), 3);
      expect(g.semesterFor(2), 4);
      expect(const TimetableGroup(id: 'x', name: 'x').semesterFor(1), isNull);
      expect(BellTimes.of(1), ('08:30', '09:50'));
      expect(BellTimes.of(1, shift: 2), ('14:50', '16:10'));
      expect(BellTimes.of(9), isNull);
    });

    test('викладач: ПІБ і скорочення', () {
      final s = StaffMember.fromJson(staffJson[1]);
      expect(s.fullName, 'Мельник Андрій Степанович');
      expect(s.shortName, 'Мельник А. С.');
      expect(StaffMember.fromJson(staffJson[2]).isActive, isFalse);
    });
  });

  test('групи: куратор, архів, фільтри (як «Групи без куратора»)', () {
    final groups = [for (final g in groupsJson()) CollegeGroup.fromJson(g)];
    expect(groups[1].curator!.fullName, 'Мельник Андрій Степанович');
    expect(groups[2].archived, isTrue);
    expect(groups.where(GroupsFilter.active.matches).length, 2);
    expect(groups.where(GroupsFilter.noCurator.matches).single.name, 'ЕК-31');
    expect(groups.where(GroupsFilter.archived.matches).single.name, 'КН-11');
    final d = CollegeGroup.fromJson(groupDetailsJson());
    expect(d.students.map((s) => s.hasAccount), [true, false]);
    expect(GroupsFilter.fromName('noCurator'), GroupsFilter.noCurator);
    expect(GroupsFilter.fromName('???'), GroupsFilter.active);
  });

  test('студенти: стан навчання й фільтри', () {
    final now = DateTime(2026, 12, 8);
    final all = [for (final s in studentsJson()) StudentRecord.fromJson(s)];
    expect(all[0].statusAt(now), StudentStatus.studying);
    expect(all[2].statusAt(now), StudentStatus.expelled);
    expect(all[0].groupLine, 'Група КН-21 · 2 курс');
    expect(all.where((s) => StudentsFilter.noAccount.matches(s, now)).single.id, 's-tkach');
    expect(all.where((s) => StudentsFilter.inactive.matches(s, now)).single.id, 's-old');
    final finished = StudentRecord.fromJson({
      ...studentsJson()[1],
      'educationDateEnd': '2026-06-30T00:00:00.000Z',
    });
    expect(finished.statusAt(now), StudentStatus.finished);
  });

  test('кабінет: фото за порядком, завідувач, тип', () {
    final c = Classroom.fromJson(classroomsJson().first);
    expect(c.photoIds, ['f1', 'f2']);
    expect(c.headName, 'Мельник Андрій Степанович');
    expect(c.kind, ClassroomKind.computer);
    expect(c.hasPassport, isTrue);
    expect(c.title, 'Ауд. 305');
    expect(Classroom.photoUrl('https://api', 'f 1'), 'https://api/classrooms/photos/f%201');
    final empty = Classroom.fromJson(classroomsJson().last);
    expect(empty.headName, isNull);
    expect(empty.kind, isNull);
    expect(empty.photoIds, isEmpty);
  });

  test('зведення дисципліни: середні показники й ризик', () {
    final s = DisciplineSummary.fromJson(disciplineSummaryJson);
    expect(s.averagePercent, 75);
    expect(s.averageGrade, 10.5);
    expect(s.totalLessons, 12);
    expect(s.students[1].atRisk, isTrue);
    expect(s.students[1].excused, 2);
    final o = JournalOption.fromJson(journalOptionsJson.first);
    expect(o.semesterNumber, 3);
    expect(o.isOwn, isTrue);
  });

  test('навантаження: ліміт, решта годин, формат', () {
    final l = TeacherLoad.fromJson(teacherLoadJson());
    expect(l.hasTeacher, isTrue);
    expect(l.exceeded, isTrue);
    expect(l.percentOfLimit, 105);
    expect(l.hasDiploma, isTrue);
    final c = l.plans.single.components.single;
    expect(c.subtotal, 118.5);
    expect(c.other, closeTo(4.5, 0.001));
    expect(formatHours(754.5), '754,5');
    expect(formatHours(720), '720');
    expect(TeacherLoad.fromJson({'teacher': null, 'plans': []}).hasTeacher, isFalse);
  });
}
