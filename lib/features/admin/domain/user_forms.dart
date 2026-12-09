/// Створення й редагування користувача адміністратором — правила
/// `CreateUserDto`, `UpdateUserByAdminDto`, `LinkTeacherDto` і
/// `AdminService` бекенду (`src/admin`), поля — як у формах вебу
/// (`features/admin/components/create-user-dialog.tsx`,
/// `user-detail-sheet.tsx`).
library;

import '../../auth/domain/app_user.dart';
import 'admin_models.dart';

/// Ролі, яким можна прив'язати картку викладача (`TEACHER_LINKABLE_ROLES`).
const teacherLinkableRoles = {
  UserRole.teacher,
  UserRole.headOfDepartment,
  UserRole.deputyDirector,
  UserRole.director,
  UserRole.administrator,
};

/// Ролі для вибору (порядок `USER_ROLE_LABELS` вебу).
const selectableRoles = [
  UserRole.student,
  UserRole.teacher,
  UserRole.scheduleDispatcher,
  UserRole.headOfDepartment,
  UserRole.deputyDirector,
  UserRole.director,
  UserRole.administrator,
];

/// `GET /admin/unlinked-students` — студенти ЄДЕБО без акаунта.
class UnlinkedStudent {
  const UnlinkedStudent({
    required this.id,
    required this.fullName,
    this.groupName,
    this.courseName,
  });

  factory UnlinkedStudent.fromJson(Map<String, dynamic> json) =>
      UnlinkedStudent(
        id: json['id'] as String,
        fullName: (json['personFIO'] as String?)?.trim() ?? '—',
        groupName: json['groupName'] as String?,
        courseName: json['courseName'] as String?,
      );

  final String id;
  final String fullName;
  final String? groupName;
  final String? courseName;

  /// `КН-21 · 2 курс`.
  String? get details {
    final parts = [?groupName, ?courseName];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}

/// `GET /admin/unlinked-teachers` — картки викладачів ЄДЕБО без акаунта.
class UnlinkedTeacher {
  const UnlinkedTeacher({
    required this.id,
    required this.fullName,
    this.positionName,
  });

  factory UnlinkedTeacher.fromJson(Map<String, dynamic> json) {
    final name = [json['lastName'], json['firstName'], json['middleName']]
        .whereType<String>()
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .join(' ');
    return UnlinkedTeacher(
      id: json['id'] as String,
      fullName: name.isEmpty ? '—' : name,
      positionName: json['positionName'] as String?,
    );
  }

  final String id;
  final String fullName;
  final String? positionName;
}

final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// Перевірка email (`@IsEmail()`); [existing] — уже наявні акаунти (бекенд
/// для створення повертає 409, а для зміни email адміністратором
/// унікальність не перевіряє й відповідає 500 — тому перевіряємо тут).
String? validateUserEmail(
  String value, {
  Iterable<AdminUser> existing = const [],
  String? exceptUserId,
}) {
  final v = value.trim();
  if (v.isEmpty) return 'Введіть email';
  if (!_email.hasMatch(v)) return 'Некоректний формат email';
  final lower = v.toLowerCase();
  final taken = existing.any(
    (u) => u.id != exceptUserId && u.email.toLowerCase() == lower,
  );
  return taken ? 'Користувач з таким email вже існує' : null;
}

/// Чернетка форми «Створити користувача».
class CreateUserDraft {
  const CreateUserDraft({
    this.email = '',
    this.role = UserRole.student,
    this.studentId,
    this.teacherId,
  });

  final String email;
  final UserRole role;
  final String? studentId;
  final String? teacherId;

  bool get needsStudent => role == UserRole.student;

  /// Картку викладача обирають для не-студентів (як у вебі); для TEACHER —
  /// обов'язково (`teacherId` у `CreateUserDto`).
  bool get allowsTeacher => role != UserRole.student;
  bool get needsTeacher => role == UserRole.teacher;

  /// Зміна ролі скидає обраного студента/викладача (як у вебі).
  CreateUserDraft withRole(UserRole value) =>
      CreateUserDraft(email: email, role: value);

  CreateUserDraft copyWith({
    String? email,
    String? studentId,
    String? teacherId,
    bool clearTeacher = false,
  }) => CreateUserDraft(
    email: email ?? this.email,
    role: role,
    studentId: studentId ?? this.studentId,
    teacherId: clearTeacher ? null : teacherId ?? this.teacherId,
  );

  /// Помилки за полями: `email`, `student`, `teacher`.
  Map<String, String> validate({Iterable<AdminUser> existing = const []}) => {
    'email': ?validateUserEmail(email, existing: existing),
    if (needsStudent && studentId == null) 'student': 'Оберіть студента',
    if (needsTeacher && teacherId == null) 'teacher': 'Оберіть викладача',
  };

  /// Тіло `POST /admin/users`.
  Map<String, Object> toJson() => {
    'email': email.trim(),
    'role': role.apiValue,
    if (needsStudent && studentId != null) 'studentId': studentId!,
    if (allowsTeacher && teacherId != null) 'teacherId': teacherId!,
  };
}

/// Зміна прив'язки картки викладача (`PATCH /admin/users/:id/teacher`).
sealed class TeacherLinkChange {
  const TeacherLinkChange();
}

class KeepTeacher extends TeacherLinkChange {
  const KeepTeacher();
}

class LinkTeacher extends TeacherLinkChange {
  const LinkTeacher(this.teacherId);

  final String teacherId;
}

class UnlinkTeacher extends TeacherLinkChange {
  const UnlinkTeacher();
}

/// Чернетка форми «Редагувати користувача».
class EditUserDraft {
  const EditUserDraft({
    required this.email,
    required this.role,
    this.teacherId,
    this.teacherName,
  });

  factory EditUserDraft.of(AdminUser u) => EditUserDraft(
    email: u.email,
    role: u.role,
    teacherId: u.teacherId,
    teacherName: u.teacherName,
  );

  final String email;
  final UserRole role;

  /// Картка викладача після збереження (`null` — без картки).
  final String? teacherId;
  final String? teacherName;

  EditUserDraft copyWith({
    String? email,
    UserRole? role,
    String? teacherId,
    String? teacherName,
    bool clearTeacher = false,
  }) => EditUserDraft(
    email: email ?? this.email,
    role: role ?? this.role,
    teacherId: clearTeacher ? null : teacherId ?? this.teacherId,
    teacherName: clearTeacher ? null : teacherName ?? this.teacherName,
  );

  bool get allowsTeacher => teacherLinkableRoles.contains(role);

  Map<String, String> validate(
    AdminUser original, {
    Iterable<AdminUser> existing = const [],
  }) => {
    'email': ?validateUserEmail(
      email,
      existing: existing,
      exceptUserId: original.id,
    ),
  };
}

/// Що саме відправити під час збереження редагування.
class UserUpdatePlan {
  const UserUpdatePlan({required this.patch, required this.teacher});

  /// Тіло `PATCH /admin/users/:id` — лише змінені `email`/`role`.
  final Map<String, Object> patch;
  final TeacherLinkChange teacher;

  bool get isEmpty => patch.isEmpty && teacher is KeepTeacher;
  bool get changesRole => patch.containsKey('role');
  bool get changesEmail => patch.containsKey('email');
}

/// Різниця між [original] і [draft]. Картка викладача змінюється лише для
/// ролей з `TEACHER_LINKABLE_ROLES` (інакше бекенд відповість 400), тож для
/// інших ролей наявну прив'язку не чіпаємо.
UserUpdatePlan planUserUpdate(AdminUser original, EditUserDraft draft) {
  final email = draft.email.trim();
  final patch = <String, Object>{
    if (email != original.email) 'email': email,
    if (draft.role != original.role) 'role': draft.role.apiValue,
  };
  TeacherLinkChange teacher = const KeepTeacher();
  if (draft.allowsTeacher && draft.teacherId != original.teacherId) {
    teacher = draft.teacherId == null
        ? const UnlinkTeacher()
        : LinkTeacher(draft.teacherId!);
  }
  return UserUpdatePlan(patch: patch, teacher: teacher);
}

/// Наслідки зміни ролі [u] на [newRole] — з коду бекенду
/// (`AdminService.update`, `UserService.updateByAdmin`, `AuthGuard`).
List<String> roleChangeConsequences(
  AdminUser u,
  UserRole newRole, {
  bool keepsTeacher = true,
}) {
  final hasTeacher = u.teacherId != null && keepsTeacher;
  return [
    'Права зміняться одразу: сервер читає роль з бази під час кожного '
        'запиту, тож відкриті сесії не завершуються, але вже наступний запит '
        'виконується з роллю «${newRole.label}». Лист користувачу не '
        'надсилається.',
    if (u.role == UserRole.headOfDepartment && u.specialties.isNotEmpty)
      'Закріплені спеціальності (${u.specialties.length}) буде видалено '
          'безповоротно — групи цих спеціальностей зникнуть із «Моєї групи». '
          'Якщо роль повернуть, їх доведеться закріпити знову (у вебкабінеті).',
    if (u.hasStudent && newRole != UserRole.student)
      'Запис студента лишиться прив\'язаним, але розділи студента (оцінки, '
          'розклад групи, опитування, вибіркові) стануть недоступні.',
    if (newRole == UserRole.student && !u.hasStudent)
      'Запис студента ЄДЕБО не прив\'язується під час зміни ролі — без нього '
          'профіль, оцінки й розклад студента не працюватимуть. Для студента '
          'краще створити окремий акаунт із вибором студента.',
    if (hasTeacher && !teacherLinkableRoles.contains(newRole))
      'Картка викладача лишиться прив\'язаною, але для ролі '
          '«${newRole.label}» журнал заняття недоступний, а змінити чи '
          'відв\'язати картку бекенд не дозволить.',
    if (newRole == UserRole.teacher && !hasTeacher)
      'Без прив\'язаної картки викладача розклад, журнал і навантаження '
          'будуть порожні.',
    if (newRole == UserRole.administrator)
      'Користувач отримає повний доступ до адміністрування: акаунти, ролі, '
          'скидання паролів і 2FA.',
    if (u.role == UserRole.administrator && newRole != UserRole.administrator)
      'Користувач втратить доступ до адміністрування.',
  ];
}

/// Наслідки зміни email адміністратором (`UserService.updateByAdmin`).
const emailChangeConsequences =
    'Email зміниться одразу, без підтвердження й без листа: користувач '
    'входитиме з новою адресою й тим самим паролем, коди 2FA на email і '
    'листи надходитимуть на нову адресу.';
