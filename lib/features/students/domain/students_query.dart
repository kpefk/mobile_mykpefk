/// Фільтри й сортування довідника студентів (на клієнті: `GET /students`
/// віддає весь список). Критерії — поля `STUDENT_LIST_SELECT` бекенду; набір
/// як у вебі (`StudentsClient.tsx`: курс, група, форма навчання, стан) плюс
/// спеціальність, освітній рівень, джерело фінансування, акаунт і особливості
/// навчання. Нічого не
/// зберігається між сесіями.
library;

import 'student_record.dart';

/// Сортування списку.
enum StudentSort {
  nameAsc('ПІБ А–Я', 'ПІБ А–Я'),
  nameDesc('ПІБ Я–А', 'ПІБ Я–А'),
  group('За групою', 'Група'),
  course('За курсом', 'Курс'),
  newest('За датою вступу (нові першими)', 'Нові');

  const StudentSort(this.label, this.shortLabel);

  final String label;

  /// Для кнопки сортування.
  final String shortLabel;
}

/// Особливості навчання (`isDualForm`, `isShortTerm`).
enum StudentFeature {
  dual('Дуальна форма'),
  shortTerm('Скорочений строк');

  const StudentFeature(this.label);

  final String label;

  bool matches(StudentRecord s) => switch (this) {
    dual => s.isDualForm,
    shortTerm => s.isShortTerm,
  };
}

/// Критерій фільтра (для чипів активних фільтрів).
enum StudentFilterField {
  course('Курс'),
  group('Група'),
  speciality('Спеціальність'),
  form('Форма навчання'),
  level('Освітній рівень'),
  funding('Фінансування'),
  account('Акаунт'),
  feature('Особливості');

  const StudentFilterField(this.label);

  final String label;
}

/// Активний критерій: поле й значення (для чипа з «×»).
typedef StudentFilterValue = ({StudentFilterField field, String value});

/// Багатокритерійний фільтр: у межах поля — «або», між полями — «і».
class StudentFilters {
  const StudentFilters({
    this.courses = const {},
    this.groups = const {},
    this.specialities = const {},
    this.forms = const {},
    this.levels = const {},
    this.fundings = const {},
    this.hasAccount,
    this.features = const {},
  });

  static const empty = StudentFilters();

  final Set<String> courses;
  final Set<String> groups;
  final Set<String> specialities;
  final Set<String> forms;
  final Set<String> levels;

  /// Джерела фінансування (`StudentRecord.fundingSource`).
  final Set<String> fundings;

  /// `true` — з акаунтом, `false` — без, `null` — усі.
  final bool? hasAccount;
  final Set<StudentFeature> features;

  bool get isEmpty => activeValues.isEmpty;

  /// Активні значення в порядку полів.
  List<StudentFilterValue> get activeValues => [
    for (final v in courses) (field: StudentFilterField.course, value: v),
    for (final v in groups) (field: StudentFilterField.group, value: v),
    for (final v in specialities)
      (field: StudentFilterField.speciality, value: v),
    for (final v in forms) (field: StudentFilterField.form, value: v),
    for (final v in levels) (field: StudentFilterField.level, value: v),
    for (final v in fundings) (field: StudentFilterField.funding, value: v),
    if (hasAccount != null)
      (
        field: StudentFilterField.account,
        value: hasAccount! ? accountYes : accountNo,
      ),
    for (final f in features)
      (field: StudentFilterField.feature, value: f.label),
  ];

  static const accountYes = 'З акаунтом';
  static const accountNo = 'Без акаунта';

  bool matches(StudentRecord s) =>
      (courses.isEmpty || courses.contains(s.courseName)) &&
      (groups.isEmpty || groups.contains(s.groupName)) &&
      (specialities.isEmpty || specialities.contains(s.speciality)) &&
      (forms.isEmpty || forms.contains(s.educationForm)) &&
      (levels.isEmpty || levels.contains(s.educationLevel)) &&
      (fundings.isEmpty || fundings.contains(s.fundingSource)) &&
      (hasAccount == null || s.hasAccount == hasAccount) &&
      features.every((f) => f.matches(s));

  static Set<T> _toggle<T>(Set<T> set, T value) =>
      set.contains(value) ? ({...set}..remove(value)) : {...set, value};

  /// Перемикає значення [value] поля [field] (для акаунта — вибір/зняття).
  StudentFilters toggle(StudentFilterField field, String value) =>
      switch (field) {
        StudentFilterField.course => _copy(courses: _toggle(courses, value)),
        StudentFilterField.group => _copy(groups: _toggle(groups, value)),
        StudentFilterField.speciality => _copy(
          specialities: _toggle(specialities, value),
        ),
        StudentFilterField.form => _copy(forms: _toggle(forms, value)),
        StudentFilterField.level => _copy(levels: _toggle(levels, value)),
        StudentFilterField.funding => _copy(fundings: _toggle(fundings, value)),
        StudentFilterField.account => _copy(
          hasAccount: () {
            final v = value == accountYes;
            return hasAccount == v ? null : v;
          },
        ),
        StudentFilterField.feature => _copy(
          features: _toggle(
            features,
            StudentFeature.values.firstWhere((f) => f.label == value),
          ),
        ),
      };

  /// Чи вибране значення.
  bool isSelected(StudentFilterField field, String value) => switch (field) {
    StudentFilterField.course => courses.contains(value),
    StudentFilterField.group => groups.contains(value),
    StudentFilterField.speciality => specialities.contains(value),
    StudentFilterField.form => forms.contains(value),
    StudentFilterField.level => levels.contains(value),
    StudentFilterField.funding => fundings.contains(value),
    StudentFilterField.account =>
      hasAccount != null && (hasAccount! ? accountYes : accountNo) == value,
    StudentFilterField.feature => features.any((f) => f.label == value),
  };

  StudentFilters _copy({
    Set<String>? courses,
    Set<String>? groups,
    Set<String>? specialities,
    Set<String>? forms,
    Set<String>? levels,
    Set<String>? fundings,
    bool? Function()? hasAccount,
    Set<StudentFeature>? features,
  }) => StudentFilters(
    courses: courses ?? this.courses,
    groups: groups ?? this.groups,
    specialities: specialities ?? this.specialities,
    forms: forms ?? this.forms,
    levels: levels ?? this.levels,
    fundings: fundings ?? this.fundings,
    hasAccount: hasAccount == null ? this.hasAccount : hasAccount(),
    features: features ?? this.features,
  );
}

/// Значення для фільтрів із завантаженого списку (без порожніх; курси — за
/// `courseId`, решта — за абеткою).
class StudentFilterOptions {
  const StudentFilterOptions(this.values);

  factory StudentFilterOptions.from(
    List<StudentRecord> students, {
    Set<String> courses = const {},
  }) {
    final courseOrder = <String, int>{};
    final groups = <String>{};
    final specialities = <String>{};
    final forms = <String>{};
    final levels = <String>{};
    final fundings = <String>{};
    for (final s in students) {
      if (s.courseName case final c? when c.trim().isNotEmpty) {
        courseOrder[c] = s.courseId ?? courseOrder[c] ?? 99;
      }
      // Групи — лише обраних курсів (як у вебі), щоб список був коротшим.
      if (s.groupName case final g? when g.trim().isNotEmpty) {
        if (courses.isEmpty || courses.contains(s.courseName)) groups.add(g);
      }
      if (s.speciality case final v? when v.trim().isNotEmpty) {
        specialities.add(v);
      }
      if (s.educationForm case final v? when v.trim().isNotEmpty) forms.add(v);
      if (s.educationLevel case final v? when v.trim().isNotEmpty) {
        levels.add(v);
      }
      if (s.fundingSource case final v?) fundings.add(v);
    }
    List<String> sorted(Set<String> s) => s.toList()..sort(compareUk);
    return StudentFilterOptions({
      StudentFilterField.course: courseOrder.keys.toList()
        ..sort((a, b) {
          final byId = courseOrder[a]!.compareTo(courseOrder[b]!);
          return byId != 0 ? byId : compareUk(a, b);
        }),
      StudentFilterField.group: groups.toList()..sort(compareGroupNames),
      StudentFilterField.speciality: sorted(specialities),
      StudentFilterField.form: sorted(forms),
      StudentFilterField.level: sorted(levels),
      StudentFilterField.funding: sorted(fundings),
      StudentFilterField.account: const [
        StudentFilters.accountYes,
        StudentFilters.accountNo,
      ],
      StudentFilterField.feature: [
        for (final f in StudentFeature.values) f.label,
      ],
    });
  }

  final Map<StudentFilterField, List<String>> values;

  List<String> operator [](StudentFilterField f) => values[f] ?? const [];
}

const _ukAlphabet = 'абвгґдеєжзиіїйклмнопрстуфхцчшщьюя';

/// Порівняння рядків за українською абеткою (без урахування регістру;
/// `String.compareTo` ставить «є», «і», «ї», «ґ» після «я»).
int compareUk(String a, String b) {
  final x = a.toLowerCase();
  final y = b.toLowerCase();
  final n = x.length < y.length ? x.length : y.length;
  for (var i = 0; i < n; i++) {
    final cx = x[i];
    final cy = y[i];
    if (cx == cy) continue;
    final ix = _ukAlphabet.indexOf(cx);
    final iy = _ukAlphabet.indexOf(cy);
    if (ix >= 0 && iy >= 0) return ix.compareTo(iy);
    if (ix >= 0) return 1; // літери після цифр і латиниці
    if (iy >= 0) return -1;
    return cx.compareTo(cy);
  }
  return x.length.compareTo(y.length);
}

/// Порівняння назв груп із числами («КН-9» перед «КН-21»).
int compareGroupNames(String a, String b) {
  final re = RegExp(r'(\d+)|(\D+)');
  final pa = re.allMatches(a.toLowerCase()).map((m) => m[0]!).toList();
  final pb = re.allMatches(b.toLowerCase()).map((m) => m[0]!).toList();
  for (var i = 0; i < pa.length && i < pb.length; i++) {
    final na = int.tryParse(pa[i]);
    final nb = int.tryParse(pb[i]);
    final c = na != null && nb != null
        ? na.compareTo(nb)
        : compareUk(pa[i], pb[i]);
    if (c != 0) return c;
  }
  return pa.length.compareTo(pb.length);
}

/// Пошук (ПІБ або група), фільтри й сортування; порожні значення
/// сортування — в кінці.
List<StudentRecord> queryStudents(
  Iterable<StudentRecord> students, {
  String search = '',
  StudentFilters filters = StudentFilters.empty,
  StudentSort sort = StudentSort.nameAsc,
}) {
  final q = search.trim().toLowerCase();
  final result = [
    for (final s in students)
      if ((q.isEmpty ||
              s.fullName.toLowerCase().contains(q) ||
              (s.groupName?.toLowerCase().contains(q) ?? false)) &&
          filters.matches(s))
        s,
  ];
  int byName(StudentRecord a, StudentRecord b) =>
      compareUk(a.fullName, b.fullName);
  int nullsLast<T>(T? a, T? b, int Function(T, T) cmp) => a == null
      ? (b == null ? 0 : 1)
      : b == null
      ? -1
      : cmp(a, b);
  result.sort(switch (sort) {
    StudentSort.nameAsc => byName,
    StudentSort.nameDesc => (a, b) => byName(b, a),
    StudentSort.group => (a, b) {
      final c = nullsLast(a.groupName, b.groupName, compareGroupNames);
      return c != 0 ? c : byName(a, b);
    },
    StudentSort.course => (a, b) {
      final c = nullsLast(a.courseId, b.courseId, (x, y) => x.compareTo(y));
      if (c != 0) return c;
      final g = nullsLast(a.groupName, b.groupName, compareGroupNames);
      return g != 0 ? g : byName(a, b);
    },
    StudentSort.newest => (a, b) {
      final c = nullsLast(
        a.educationBegin,
        b.educationBegin,
        (x, y) => y.compareTo(x),
      );
      return c != 0 ? c : byName(a, b);
    },
  });
  return result;
}
