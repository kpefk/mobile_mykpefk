import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/search_picker_sheet.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/application/session_controller.dart';
import '../../auth/domain/app_user.dart';
import '../application/admin_providers.dart';
import '../domain/admin_models.dart';
import '../domain/user_forms.dart';

void _snack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

Future<UserRole?> _pickRole(BuildContext context, UserRole selected) =>
    showSearchPicker<UserRole>(
      context,
      title: 'Роль',
      searchHint: 'Роль',
      selected: selected,
      options: [
        for (final r in selectableRoles) PickerOption(value: r, title: r.label),
      ],
    );

/// «Створити користувача» (`/users/new[?role=TEACHER]`, адміністратор):
/// email, роль, для студента — запис ЄДЕБО без акаунта (обов'язково), для
/// інших ролей — картка викладача (для викладача обов'язково). Поля й
/// правила — як `create-user-dialog.tsx` вебу та `CreateUserDto`.
class CreateUserScreen extends ConsumerStatefulWidget {
  const CreateUserScreen({super.key, this.initialRole, this.initialStudentId});

  final UserRole? initialRole;

  /// Студент, обраний наперед (з картки довідника) — якщо він ще без акаунта.
  final String? initialStudentId;

  @override
  ConsumerState<CreateUserScreen> createState() => _CreateUserScreenState();
}

class _CreateUserScreenState extends ConsumerState<CreateUserScreen> {
  late CreateUserDraft _draft = CreateUserDraft(
    role: widget.initialRole ?? UserRole.student,
  );
  final _email = TextEditingController();
  String? _studentLabel;
  String? _teacherLabel;
  Map<String, String> _errors = const {};
  String? _submitError;
  bool _saving = false;
  bool _presetApplied = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _chooseRole() async {
    final role = await _pickRole(context, _draft.role);
    if (role == null || role == _draft.role || !mounted) return;
    setState(() {
      _draft = _draft.withRole(role);
      _studentLabel = null;
      _teacherLabel = null;
      _errors = const {};
    });
  }

  Future<void> _chooseStudent(List<UnlinkedStudent> students) async {
    final id = await showSearchPicker<String>(
      context,
      title: 'Студент без акаунта',
      searchHint: 'ПІБ або група',
      selected: _draft.studentId,
      options: [
        for (final s in students)
          PickerOption(value: s.id, title: s.fullName, subtitle: s.details),
      ],
    );
    if (id == null || !mounted) return;
    final s = students.firstWhere((s) => s.id == id);
    setState(() {
      _draft = _draft.copyWith(studentId: id);
      _studentLabel = [s.fullName, ?s.groupName].join(' · ');
    });
  }

  Future<void> _chooseTeacher(List<UnlinkedTeacher> teachers) async {
    final id = await showSearchPicker<String>(
      context,
      title: 'Викладач без акаунта',
      searchHint: 'Прізвище або посада',
      selected: _draft.teacherId,
      options: [
        for (final t in teachers)
          PickerOption(
            value: t.id,
            title: t.fullName,
            subtitle: t.positionName,
          ),
      ],
    );
    if (id == null || !mounted) return;
    setState(() {
      _draft = _draft.copyWith(teacherId: id);
      _teacherLabel = teachers.firstWhere((t) => t.id == id).fullName;
    });
  }

  Future<void> _submit() async {
    final draft = _draft.copyWith(email: _email.text);
    final errors = draft.validate(
      existing: ref.read(adminUsersProvider).value ?? const [],
    );
    setState(() {
      _draft = draft;
      _errors = errors;
      _submitError = null;
    });
    if (errors.isNotEmpty) return;
    setState(() => _saving = true);
    try {
      final user = await ref.read(adminActionsProvider).create(draft);
      if (!mounted) return;
      _snack(
        context,
        'Акаунт для ${user.email} створено. Тимчасовий пароль надіслано '
        'на email.',
      );
      context.pushReplacement(Routes.user(user.id));
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _submitError = errorMessageOf(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final d = _draft;
    final students = d.needsStudent
        ? ref.watch(unlinkedStudentsProvider)
        : null;
    // Студент із картки довідника — підставляємо, щойно список завантажився.
    final preset = widget.initialStudentId;
    if (preset != null && !_presetApplied && students?.value != null) {
      _presetApplied = true;
      final s = students!.value!.where((s) => s.id == preset).firstOrNull;
      if (s != null) {
        _draft = _draft.copyWith(studentId: s.id);
        _studentLabel = [s.fullName, ?s.groupName].join(' · ');
      }
    }
    final teachers = d.allowsTeacher
        ? ref.watch(unlinkedTeachersProvider)
        : null;

    return Scaffold(
      appBar: TopBar(
        title: 'Новий користувач',
        onBack: () => backOrGo(context, Routes.users),
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.s2,
          AppSpace.screen,
          AppSpace.s6,
        ),
        children: [
          Text(
            'Буде створено акаунт із тимчасовим паролем — сервер надішле його '
            'листом на вказаний email. Пароль у застосунку не показується.',
            style: AppText.body.copyWith(color: c.mutedForeground),
          ),
          const SizedBox(height: AppSpace.s5),
          AppTextField(
            label: 'Email',
            required: true,
            controller: _email,
            hint: 'user@kpefk.com.ua',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            errorText: _errors['email'],
          ),
          const SizedBox(height: AppSpace.s4),
          AppSelectField(
            label: 'Роль',
            required: true,
            value: d.role.label,
            onTap: _saving ? null : _chooseRole,
          ),
          if (students != null) ...[
            const SizedBox(height: AppSpace.s4),
            AppSelectField(
              label: 'Студент',
              required: true,
              value: _studentLabel,
              placeholder: 'Оберіть студента ЄДЕБО',
              loading: students.isLoading,
              errorText:
                  _errors['student'] ??
                  (students.hasError ? errorMessageOf(students.error!) : null),
              helperText: students.value?.isEmpty == true
                  ? 'Усі студенти вже мають акаунти'
                  : null,
              onTap: _saving || !students.hasValue
                  ? null
                  : () => _chooseStudent(students.value!),
            ),
          ],
          if (teachers != null) ...[
            const SizedBox(height: AppSpace.s4),
            AppSelectField(
              label: d.needsTeacher ? 'Викладач' : 'Картка викладача',
              required: d.needsTeacher,
              value: _teacherLabel,
              placeholder: d.needsTeacher
                  ? 'Оберіть викладача ЄДЕБО'
                  : 'Необов\'язково',
              loading: teachers.isLoading,
              errorText:
                  _errors['teacher'] ??
                  (teachers.hasError ? errorMessageOf(teachers.error!) : null),
              helperText: teachers.value?.isEmpty == true
                  ? 'Усі викладачі вже мають акаунти'
                  : d.needsTeacher
                  ? null
                  : 'Якщо людина веде заняття — прив\'яжіть її картку, тоді '
                        'їй будуть доступні журнал і власний розклад.',
              onClear: d.needsTeacher
                  ? null
                  : () => setState(() {
                      _draft = _draft.copyWith(clearTeacher: true);
                      _teacherLabel = null;
                    }),
              onTap: _saving || !teachers.hasValue
                  ? null
                  : () => _chooseTeacher(teachers.value!),
            ),
          ],
          if (_submitError != null) ...[
            const SizedBox(height: AppSpace.s4),
            AppAlert(tone: AppAlertTone.error, message: _submitError!),
          ],
          const SizedBox(height: AppSpace.s6),
          AppButton(
            label: 'Створити',
            leading: const Icon(LucideIcons.userPlus, size: 20),
            loading: _saving,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

/// «Редагувати користувача» (`/users/:id/edit`, адміністратор): email, роль
/// і картка викладача (для ролей, яким бекенд дозволяє прив'язку). Перед
/// збереженням — діалог із наслідками з коду бекенду.
class EditUserScreen extends ConsumerWidget {
  const EditUserScreen({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(adminUserProvider(userId));
    return Scaffold(
      appBar: TopBar(
        title: 'Редагувати',
        subtitle: user.value?.displayName,
        onBack: () => backOrGo(context, Routes.user(userId)),
      ),
      body: user.when(
        skipLoadingOnRefresh: true,
        skipLoadingOnReload: true,
        loading: () => const LoadingView(),
        error: (e, _) => MessageView.error(
          e,
          onRetry: () => ref.invalidate(adminUserProvider(userId)),
        ),
        data: (u) => _EditUserForm(key: ValueKey(u.id), user: u),
      ),
    );
  }
}

class _EditUserForm extends ConsumerStatefulWidget {
  const _EditUserForm({super.key, required this.user});

  final AdminUser user;

  @override
  ConsumerState<_EditUserForm> createState() => _EditUserFormState();
}

class _EditUserFormState extends ConsumerState<_EditUserForm> {
  late EditUserDraft _draft = EditUserDraft.of(widget.user);
  late final _email = TextEditingController(text: widget.user.email);
  Map<String, String> _errors = const {};
  String? _submitError;
  bool _saving = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  bool get _isSelf => ref.read(currentUserIdProvider) == widget.user.id;

  Future<void> _chooseRole() async {
    final role = await _pickRole(context, _draft.role);
    if (role == null || !mounted) return;
    setState(() => _draft = _draft.copyWith(role: role));
  }

  Future<void> _chooseTeacher(List<UnlinkedTeacher> teachers) async {
    final u = widget.user;
    final options = [
      if (u.teacherId != null)
        PickerOption(
          value: u.teacherId!,
          title: u.teacherName ?? 'Поточна картка',
          subtitle: 'Прив\'язана зараз',
        ),
      for (final t in teachers)
        PickerOption(value: t.id, title: t.fullName, subtitle: t.positionName),
    ];
    final id = await showSearchPicker<String>(
      context,
      title: 'Картка викладача',
      searchHint: 'Прізвище або посада',
      selected: _draft.teacherId,
      options: options,
    );
    if (id == null || !mounted) return;
    setState(
      () => _draft = _draft.copyWith(
        teacherId: id,
        teacherName: options.firstWhere((o) => o.value == id).title,
      ),
    );
  }

  /// Тексти підтвердження для [plan].
  List<String> _consequences(UserUpdatePlan plan) {
    final u = widget.user;
    return [
      if (plan.changesEmail)
        'Email: ${u.email} → ${plan.patch['email']}. $emailChangeConsequences',
      if (plan.changesRole) ...[
        'Роль: «${u.role.label}» → «${_draft.role.label}».',
        ...roleChangeConsequences(
          u,
          _draft.role,
          keepsTeacher: plan.teacher is! UnlinkTeacher,
        ),
      ],
      switch (plan.teacher) {
        LinkTeacher() =>
          'Буде прив\'язано картку викладача «${_draft.teacherName}»'
              '${u.teacherId == null ? '' : ' (поточну картку буде звільнено)'}'
              ': власний розклад, журнал заняття й навантаження '
              'показуватимуть заняття цієї картки.',
        UnlinkTeacher() =>
          'Картку викладача «${u.teacherName ?? ''}» буде відв\'язано: '
              'власний розклад, журнал заняття й навантаження акаунта стануть '
              'порожні, а розділи «Для викладачів» зникнуть з меню.',
        KeepTeacher() => '',
      },
    ].where((s) => s.isNotEmpty).toList();
  }

  Future<void> _save() async {
    final u = widget.user;
    final draft = _draft.copyWith(email: _email.text.trim());
    final errors = draft.validate(
      u,
      existing: ref.read(adminUsersProvider).value ?? const [],
    );
    setState(() {
      _draft = draft;
      _errors = errors;
      _submitError = null;
    });
    if (errors.isNotEmpty) return;
    final plan = planUserUpdate(u, draft);
    if (plan.isEmpty) {
      _snack(context, 'Змін немає');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Зберегти зміни?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s3,
            children: [for (final line in _consequences(plan)) Text(line)],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Скасувати'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Зберегти'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref.read(adminActionsProvider).update(u, plan);
      if (!mounted) return;
      _snack(context, 'Дані користувача оновлено');
      backOrGo(context, Routes.user(u.id));
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _submitError = errorMessageOf(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final u = widget.user;
    final self = _isSelf;
    final d = _draft;
    final teachers = d.allowsTeacher
        ? ref.watch(unlinkedTeachersProvider)
        : null;

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.s2,
        AppSpace.screen,
        AppSpace.s6,
      ),
      children: [
        AppTextField(
          label: 'Email',
          required: true,
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          errorText: _errors['email'],
          helperText: 'Змінюється одразу, без листа-підтвердження.',
        ),
        const SizedBox(height: AppSpace.s4),
        AppSelectField(
          label: 'Роль',
          required: true,
          value: d.role.label,
          enabled: !self,
          helperText: self
              ? 'Власну роль змінювати не можна — інакше можна втратити '
                    'доступ до адміністрування.'
              : d.role != u.role
              ? 'Зараз: ${u.role.label}'
              : null,
          onTap: _saving || self ? null : _chooseRole,
        ),
        if (teachers != null) ...[
          const SizedBox(height: AppSpace.s4),
          AppSelectField(
            label: 'Картка викладача',
            value: d.teacherName ?? (d.teacherId == null ? null : '—'),
            placeholder: 'Не прив\'язано',
            loading: teachers.isLoading,
            errorText: teachers.hasError
                ? errorMessageOf(teachers.error!)
                : null,
            helperText:
                'Картка ЄДЕБО, за якою будуються розклад, журнал '
                'і навантаження.',
            onClear: () =>
                setState(() => _draft = _draft.copyWith(clearTeacher: true)),
            onTap: _saving || !teachers.hasValue
                ? null
                : () => _chooseTeacher(teachers.value!),
          ),
        ] else if (u.teacherName != null) ...[
          const SizedBox(height: AppSpace.s4),
          AppAlert(
            message:
                'Картка викладача «${u.teacherName}» лишається прив\'язаною; '
                'для ролі «${d.role.label}» змінити її не можна.',
          ),
        ],
        if (u.role == UserRole.headOfDepartment &&
            d.role == UserRole.headOfDepartment) ...[
          const SizedBox(height: AppSpace.s4),
          Text(
            'Закріплені спеціальності завідувача змінюються у вебкабінеті.',
            style: AppText.caption.copyWith(color: c.mutedForeground),
          ),
        ],
        if (_submitError != null) ...[
          const SizedBox(height: AppSpace.s4),
          AppAlert(tone: AppAlertTone.error, message: _submitError!),
        ],
        const SizedBox(height: AppSpace.s6),
        AppButton(label: 'Зберегти', loading: _saving, onPressed: _save),
      ],
    );
  }
}
