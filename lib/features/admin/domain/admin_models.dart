/// Адміністрування — `src/admin` бекенду (`AdminDashboardStatsDto`,
/// `UserEntity` з профілями студента/викладача).
library;

import '../../auth/domain/app_user.dart';

/// `GET /admin/dashboard-stats`.
class AdminStats {
  const AdminStats({
    required this.usersTotal,
    required this.usersActive,
    required this.usersInactive,
    required this.neverLoggedIn,
    required this.byRole,
    required this.studentsTotal,
    required this.studentsStudying,
    required this.studentsWithAccount,
    required this.teachersTotal,
    required this.teachersActive,
    required this.teachersWithAccount,
    required this.groupsTotal,
    required this.groupsActive,
    required this.groupsArchived,
    required this.groupsWithoutCurator,
  });

  factory AdminStats.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> m(String k) =>
        json[k] is Map ? Map<String, dynamic>.from(json[k] as Map) : const {};
    int n(Map<String, dynamic> o, String k) => (o[k] as num?)?.toInt() ?? 0;
    final users = m('users');
    final students = m('students');
    final teachers = m('teachers');
    final groups = m('groups');
    final rawRoles = users['byRole'];
    return AdminStats(
      usersTotal: n(users, 'total'),
      usersActive: n(users, 'active'),
      usersInactive: n(users, 'inactive'),
      neverLoggedIn: n(users, 'neverLoggedIn'),
      byRole: {
        if (rawRoles is Map)
          for (final e in rawRoles.entries)
            UserRole.fromApi(e.key): (e.value as num?)?.toInt() ?? 0,
      }..remove(UserRole.unknown),
      studentsTotal: n(students, 'total'),
      studentsStudying: n(students, 'studying'),
      studentsWithAccount: n(students, 'withAccount'),
      teachersTotal: n(teachers, 'total'),
      teachersActive: n(teachers, 'active'),
      teachersWithAccount: n(teachers, 'withAccount'),
      groupsTotal: n(groups, 'total'),
      groupsActive: n(groups, 'active'),
      groupsArchived: n(groups, 'archived'),
      groupsWithoutCurator: n(groups, 'withoutCurator'),
    );
  }

  final int usersTotal;
  final int usersActive;
  final int usersInactive;

  /// Акаунти з `isFirstLogin` (ще не входили або пароль щойно скинуто).
  final int neverLoggedIn;
  final Map<UserRole, int> byRole;
  final int studentsTotal;
  final int studentsStudying;
  final int studentsWithAccount;
  final int teachersTotal;
  final int teachersActive;
  final int teachersWithAccount;
  final int groupsTotal;
  final int groupsActive;
  final int groupsArchived;
  final int groupsWithoutCurator;

  /// Викладачі (працюють) без акаунту — оцінка: активні мінус з акаунтом.
  int get teachersWithoutAccount =>
      (teachersActive - teachersWithAccount).clamp(0, teachersActive);

  int role(UserRole r) => byRole[r] ?? 0;

  /// Адміністрація й керівництво (як фільтр «Адміністрація»).
  int get staffAccounts =>
      UserRole.values.where(isStaffRole).fold(0, (s, r) => s + role(r));

  /// Частка (0…100) з обмеженням.
  static int percent(int part, int whole) =>
      whole <= 0 ? 0 : (part * 100 / whole).round().clamp(0, 100);
}

/// Не студент і не викладач (керівництво, диспетчер, адміністратор).
bool isStaffRole(UserRole r) =>
    r != UserRole.student && r != UserRole.teacher && r != UserRole.unknown;

/// Користувач в адмінці (`UserEntity` + `student`/`teacher`/`supervisedSpecialties`).
class AdminUser {
  const AdminUser({
    required this.id,
    required this.email,
    required this.role,
    required this.isActive,
    this.isFirstLogin = false,
    this.isTwoFactorEnabled = false,
    this.twoFactorMethod,
    this.studentName,
    this.groupName,
    this.hasStudent = false,
    this.teacherId,
    this.teacherName,
    this.positionName,
    this.specialties = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    final student = json['student'];
    final teacher = json['teacher'];
    String? teacherName;
    String? position;
    if (teacher is Map) {
      final parts = [
        teacher['lastName'],
        teacher['firstName'],
        teacher['middleName'],
      ].whereType<String>().map((p) => p.trim()).where((p) => p.isNotEmpty);
      teacherName = parts.isEmpty ? null : parts.join(' ');
      position = teacher['positionName'] as String?;
    }
    final method = json['twoFactorMethod'] as String?;
    return AdminUser(
      id: json['id'] as String,
      email: json['email'] as String,
      role: UserRole.fromApi(json['role']),
      isActive: json['isActive'] != false,
      isFirstLogin: json['isFirstLogin'] == true,
      isTwoFactorEnabled: json['isTwoFactorEnabled'] == true,
      twoFactorMethod: method == null || method == 'NONE' ? null : method,
      studentName: student is Map ? student['personFIO'] as String? : null,
      groupName: student is Map ? student['groupName'] as String? : null,
      hasStudent: student is Map,
      teacherId: teacher is Map ? teacher['id'] as String? : null,
      teacherName: teacherName,
      positionName: position,
      specialties: [
        for (final s in (json['supervisedSpecialties'] as List? ?? const []))
          if (s is Map) '${s['code'] ?? ''} ${s['name'] ?? ''}'.trim(),
      ],
      createdAt: _date(json['createdAt']),
      updatedAt: _date(json['updatedAt']),
    );
  }

  final String id;
  final String email;
  final UserRole role;
  final bool isActive;
  final bool isFirstLogin;
  final bool isTwoFactorEnabled;

  /// `EMAIL` / `TOTP`; `null` — вимкнено.
  final String? twoFactorMethod;
  final String? studentName;
  final String? groupName;

  /// Прив'язано запис студента (`student` у відповіді).
  final bool hasStudent;

  /// Прив'язана картка викладача (`teacher.id`).
  final String? teacherId;
  final String? teacherName;
  final String? positionName;
  final List<String> specialties;
  final DateTime? createdAt;

  /// Остання зміна запису — для деактивованих це орієнтовна дата деактивації.
  final DateTime? updatedAt;

  String get displayName {
    final n = (studentName ?? teacherName)?.trim();
    return n == null || n.isEmpty ? email : n;
  }

  bool get twoFactorOn => isTwoFactorEnabled || twoFactorMethod != null;

  /// `Увімкнено (застосунок)` / `Увімкнено (email)` / `Вимкнено`.
  String get twoFactorLabel => !twoFactorOn
      ? 'Вимкнено'
      : twoFactorMethod == 'TOTP'
      ? 'Увімкнено (застосунок)'
      : 'Увімкнено (email)';
}

DateTime? _date(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toLocal() : null;

/// Фільтри списку користувачів (`FilterChip`).
enum UsersFilter {
  all('Усі'),
  students('Студенти'),
  teachers('Викладачі'),
  staff('Адміністрація'),
  inactive('Деактивовані'),

  /// Немає серед чипів у макеті — перехід із «Потребує уваги».
  neverLoggedIn('Ще не входили');

  const UsersFilter(this.label);

  final String label;

  bool matches(AdminUser u) => switch (this) {
    all => true,
    students => u.role == UserRole.student,
    teachers => u.role == UserRole.teacher,
    staff => isStaffRole(u.role),
    inactive => !u.isActive,
    neverLoggedIn => u.isFirstLogin,
  };

  /// Чипи списку (як у макеті).
  static const chips = [all, students, teachers, staff, inactive];

  static UsersFilter fromName(String? name) =>
      values.where((f) => f.name == name).firstOrNull ?? all;
}

/// Пошук і фільтр списку (бекенд віддає всіх користувачів одним запитом,
/// без пагінації й пошуку на сервері).
List<AdminUser> filterUsers(
  List<AdminUser> users, {
  UsersFilter filter = UsersFilter.all,
  String query = '',
}) {
  final q = query.trim().toLowerCase();
  return [
    for (final u in users)
      if (filter.matches(u) &&
          (q.isEmpty ||
              u.displayName.toLowerCase().contains(q) ||
              u.email.toLowerCase().contains(q)))
        u,
  ];
}

/// Кількість користувачів для кожного фільтра (лічильники чипів).
Map<UsersFilter, int> countByFilter(List<AdminUser> users) => {
  for (final f in UsersFilter.values) f: users.where(f.matches).length,
};
