import 'package:flutter/widgets.dart' show StringCharacters;

import '../../auth/domain/app_user.dart';

/// Навчальні дані студента — `StudentDataEntity` бекенду
/// (`src/auth/entities/student-profile.entity.ts`).
class StudentData {
  const StudentData({
    this.personFio,
    this.birthday,
    this.groupName,
    this.educationFormName,
    this.courseName,
    this.budgetTransferCategoryName,
    this.qualificationGroupName,
    this.studyProgramName,
    this.educationDateBegin,
  });

  factory StudentData.fromJson(Map<String, dynamic> json) => StudentData(
    personFio: _str(json['personFIO']),
    birthday: _date(json['birthday']),
    groupName: _str(json['groupName']),
    educationFormName: _str(json['educationFormName']),
    courseName: _str(json['courseName']),
    budgetTransferCategoryName: _str(json['budgetTransferCategoryName']),
    qualificationGroupName: _str(json['qualificationGroupName']),
    studyProgramName: _str(json['studyProgramName']),
    educationDateBegin: _date(json['educationDateBegin']),
  );

  final String? personFio;
  final DateTime? birthday;
  final String? groupName;
  final String? educationFormName;

  /// `2 курс`.
  final String? courseName;
  final String? budgetTransferCategoryName;
  final String? qualificationGroupName;
  final String? studyProgramName;
  final DateTime? educationDateBegin;
}

/// Профіль поточного користувача — `GET /auth/profile`
/// (`UserEntity`, для студента — `StudentProfileEntity`).
class Profile {
  const Profile({
    required this.id,
    required this.email,
    required this.role,
    this.isTwoFactorEnabled = false,
    this.twoFactorMethod,
    this.student,
    this.teacherName,
    this.teacherPosition,
    this.teacherShortName,
    this.hasTeacherProfile = false,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    final student = json['student'];
    final teacher = json['teacher'];
    String? teacherName;
    String? teacherPosition;
    String? teacherShortName;
    if (teacher is Map) {
      final last = _str(teacher['lastName']);
      final initials = [teacher['firstName'], teacher['middleName']]
          .map(_str)
          .whereType<String>()
          .map((p) => '${p.characters.first}.')
          .join(' ');
      if (last != null) {
        teacherShortName = initials.isEmpty ? last : '$last $initials';
      }
      final parts = [
        teacher['lastName'],
        teacher['firstName'],
        teacher['middleName'],
      ].whereType<String>().where((p) => p.trim().isNotEmpty);
      teacherName = parts.isEmpty ? null : parts.join(' ');
      teacherPosition = _str(teacher['positionName']);
    }
    final method = _str(json['twoFactorMethod']);
    return Profile(
      id: json['id'] as String,
      email: json['email'] as String,
      role: UserRole.fromApi(json['role']),
      isTwoFactorEnabled: json['isTwoFactorEnabled'] == true,
      twoFactorMethod: method == null || method == 'NONE' ? null : method,
      student: student is Map
          ? StudentData.fromJson(Map<String, dynamic>.from(student))
          : null,
      teacherName: teacherName,
      teacherPosition: teacherPosition,
      teacherShortName: teacherShortName,
      hasTeacherProfile: teacher is Map,
    );
  }

  final String id;
  final String email;
  final UserRole role;
  final bool isTwoFactorEnabled;

  /// `EMAIL` / `TOTP`; `null` — 2FA вимкнена.
  final String? twoFactorMethod;
  final StudentData? student;
  final String? teacherName;
  final String? teacherPosition;

  /// `Мельник А. С.` (як `shortName` у розкладі).
  final String? teacherShortName;

  /// До акаунта прив'язано картку викладача (`teacher` у відповіді).
  final bool hasTeacherProfile;

  bool get twoFactorOn => isTwoFactorEnabled || twoFactorMethod != null;

  String get displayName => student?.personFio ?? teacherName ?? email;

  /// Ім'я для привітання: `Коваль Олена Вікторівна` → `Олена`.
  String? get firstName {
    final full = student?.personFio ?? teacherName;
    if (full == null) return null;
    final parts = full.trim().split(RegExp(r'\s+'));
    return parts.length >= 2 ? parts[1] : parts.first;
  }
}

String? _str(Object? v) => v is String && v.trim().isNotEmpty ? v.trim() : null;

DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v) : null;
