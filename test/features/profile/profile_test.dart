import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mykpefk/features/auth/domain/app_user.dart';
import 'package:mobile_mykpefk/features/profile/domain/profile.dart';

import '../../support/fixtures.dart';

void main() {
  test('розбирає StudentProfileEntity', () {
    final p = Profile.fromJson(studentProfileJson);
    expect(p.role, UserRole.student);
    expect(p.displayName, 'Коваль Олена Вікторівна');
    expect(p.firstName, 'Олена');
    expect(p.twoFactorOn, isTrue);
    expect(p.student!.groupName, 'КН-21');
    expect(p.student!.courseName, '2 курс');
    expect(p.student!.studyProgramName, 'Інженерія програмного забезпечення');
    expect(p.student!.birthday, DateTime.utc(2009, 4, 17));
  });

  test('викладач без student і з вимкненою 2FA', () {
    final p = Profile.fromJson({
      'id': 't1',
      'email': 'melnyk@kpefk.com.ua',
      'role': 'TEACHER',
      'isTwoFactorEnabled': false,
      'twoFactorMethod': 'NONE',
      'student': null,
      'teacher': {
        'id': 'tt1',
        'lastName': 'Мельник',
        'firstName': 'Андрій',
        'middleName': 'Степанович',
        'positionName': 'Викладач',
      },
    });
    expect(p.student, isNull);
    expect(p.displayName, 'Мельник Андрій Степанович');
    expect(p.teacherPosition, 'Викладач');
    expect(p.twoFactorOn, isFalse);
  });
}
