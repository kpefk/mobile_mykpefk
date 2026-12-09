/// Ролі користувачів — `enum UserRole` у `schema.prisma` бекенду.
enum UserRole {
  student('STUDENT'),
  teacher('TEACHER'),
  scheduleDispatcher('SCHEDULE_DISPATCHER'),
  headOfDepartment('HEAD_OF_DEPARTMENT'),
  deputyDirector('DEPUTY_DIRECTOR'),
  director('DIRECTOR'),
  administrator('ADMINISTRATOR'),
  unknown('');

  const UserRole(this.apiValue);

  final String apiValue;

  static UserRole fromApi(Object? value) => UserRole.values.firstWhere(
    (r) => r.apiValue == value,
    orElse: () => UserRole.unknown,
  );

  /// Керівництво (завідувач, заступник, директор).
  bool get isManagement =>
      this == headOfDepartment || this == deputyDirector || this == director;

  /// Підпис ролі (як `USER_ROLE_LABELS` вебу).
  String get label => switch (this) {
    student => 'Студент',
    teacher => 'Викладач',
    scheduleDispatcher => 'Диспетчер розкладу',
    headOfDepartment => 'Завідувач відділення',
    deputyDirector => 'Заступник директора',
    director => 'Директор',
    administrator => 'Адміністратор',
    unknown => 'Користувач',
  };
}

/// Поточний користувач — відповідь `GET /auth/profile` (`UserEntity`,
/// для студента — `StudentProfileEntity`). Беремо лише те, що потрібно UI.
class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.role,
    this.fullName,
    this.groupName,
    this.isFirstLogin = false,
    this.hasTeacherProfile = false,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final student = json['student'];
    final teacher = json['teacher'];

    String? fullName;
    String? groupName;
    if (student is Map) {
      fullName = student['personFIO'] as String?;
      groupName = student['groupName'] as String?;
    } else if (teacher is Map) {
      final parts = [
        teacher['lastName'],
        teacher['firstName'],
        teacher['middleName'],
      ].whereType<String>().where((p) => p.isNotEmpty);
      fullName = parts.isEmpty ? null : parts.join(' ');
    }

    return AppUser(
      id: json['id'] as String,
      email: json['email'] as String,
      role: UserRole.fromApi(json['role']),
      fullName: fullName,
      groupName: groupName,
      isFirstLogin: json['isFirstLogin'] == true,
      hasTeacherProfile: teacher is Map,
    );
  }

  final String id;
  final String email;
  final UserRole role;
  final String? fullName;
  final String? groupName;
  final bool isFirstLogin;

  /// До акаунта прив'язано картку викладача (`teacher` у `GET /auth/profile`,
  /// `UserService.findById` включає її для всіх ролей). Керівництво й
  /// адміністратор із карткою теж ведуть заняття — як `hasTeacherProfile`
  /// у `sidebar.tsx` вебу.
  final bool hasTeacherProfile;

  String get displayName => fullName ?? email;
}
