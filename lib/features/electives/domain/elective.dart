/// Вибіркові дисципліни студента — `GET /electives/my-blocks`
/// (`ElectiveBlockSeason` з `block` і `offerings.component`),
/// `GET /electives/my-selections` (`StudentElectiveSelection`),
/// `POST /electives/selections`, `DELETE /electives/selections/:id`.
library;

/// `CatalogStatus` сезону блоку.
enum CatalogStatus {
  draft('Підготовка'),
  open('Вибір відкрито'),
  late('Продовжений вибір'),
  closed('Вибір завершено');

  const CatalogStatus(this.label);

  final String label;

  static CatalogStatus fromApi(Object? v) => switch (v) {
    'OPEN' => open,
    'LATE' => late,
    'CLOSED' => closed,
    _ => draft,
  };

  /// Можна обрати (`OPEN_STATUSES` у `electives.service.ts`).
  bool get canSelect => this == open || this == late;

  /// Скасувати вибір можна лише в OPEN (`studentCancelSelection`).
  bool get canCancel => this == open;
}

/// `SelectionStatus`.
enum SelectionStatus {
  pending('Очікує підтвердження'),
  confirmed('Підтверджено'),
  cancelled('Скасовано');

  const SelectionStatus(this.label);

  final String label;

  static SelectionStatus fromApi(Object? v) => switch (v) {
    'CONFIRMED' => confirmed,
    'CANCELLED' => cancelled,
    _ => pending,
  };
}

/// Prisma `Decimal` (ЄКТС) приходить рядком: `"3.5"`.
double? _decimal(Object? v) => switch (v) {
  num n => n.toDouble(),
  String s => double.tryParse(s),
  _ => null,
};

String? _controlForm(Object? v) => switch (v) {
  'EXAM' => 'Екзамен',
  'CREDIT' => 'Залік',
  'GRADED_CREDIT' => 'Диф. залік',
  _ => null,
};

/// Дисципліна-варіант (`CurriculumComponent` + семестр блоку).
class ElectiveComponent {
  const ElectiveComponent({
    required this.id,
    required this.name,
    this.ects,
    this.hours,
    this.controlForm,
  });

  /// [semester] — семестр блоку: з `terms` беремо відповідний.
  factory ElectiveComponent.fromJson(Map<String, dynamic> json, {int? semester}) {
    final terms = [
      for (final t in (json['terms'] as List? ?? const []))
        if (t is Map) Map<String, dynamic>.from(t),
    ];
    final term = terms
            .where((t) => semester != null && t['semesterNumber'] == semester)
            .firstOrNull ??
        terms.firstOrNull;
    return ElectiveComponent(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Дисципліна',
      ects: term == null ? null : _decimal(term['ects']),
      hours: (term?['hours'] as num?)?.toInt(),
      controlForm: term == null ? null : _controlForm(term['controlForm']),
    );
  }

  final String id;
  final String name;
  final double? ects;
  final int? hours;
  final String? controlForm;

  /// `3 кредити ЄКТС · 90 год · Залік`.
  String get meta => [
    if (ects != null)
      '${ects! == ects!.roundToDouble() ? ects!.toInt() : ects.toString().replaceAll('.', ',')} ЄКТС',
    if (hours != null) '$hours год',
    ?controlForm,
  ].join(' · ');
}

class ElectiveOffering {
  const ElectiveOffering({
    required this.component,
    this.description,
    this.isHigherEd = false,
  });

  factory ElectiveOffering.fromJson(Map<String, dynamic> json, {int? semester}) =>
      ElectiveOffering(
        component: ElectiveComponent.fromJson(
          Map<String, dynamic>.from(json['component'] as Map),
          semester: semester,
        ),
        description: (json['description'] as String?)?.trim().isNotEmpty == true
            ? (json['description'] as String).trim()
            : null,
        isHigherEd: json['isHigherEd'] == true,
      );

  final ElectiveComponent component;
  final String? description;

  /// ВК вищої освіти — лише з дозволу директора (бекенд відповідає 403).
  final bool isHigherEd;
}

/// Блок вибору на навчальний рік (`ElectiveBlockSeason`; `id` — `seasonId`).
class ElectiveSeason {
  const ElectiveSeason({
    required this.id,
    required this.academicYear,
    required this.status,
    required this.blockName,
    required this.semesterNumber,
    this.offerings = const [],
  });

  factory ElectiveSeason.fromJson(Map<String, dynamic> json) {
    final block = Map<String, dynamic>.from(json['block'] as Map? ?? const {});
    final semester = (block['semesterNumber'] as num?)?.toInt() ?? 0;
    return ElectiveSeason(
      id: json['id'] as String,
      academicYear: json['academicYear'] as String? ?? '',
      status: CatalogStatus.fromApi(json['catalogStatus']),
      blockName: block['name'] as String? ?? 'Блок вибіркових дисциплін',
      semesterNumber: semester,
      offerings: [
        for (final o in (json['offerings'] as List? ?? const []))
          ElectiveOffering.fromJson(
            Map<String, dynamic>.from(o as Map),
            semester: semester,
          ),
      ],
    );
  }

  final String id;
  final String academicYear;
  final CatalogStatus status;
  final String blockName;
  final int semesterNumber;
  final List<ElectiveOffering> offerings;
}

/// Мій вибір (`GET /electives/my-selections`; скасовані бекенд не віддає).
class ElectiveSelection {
  const ElectiveSelection({
    required this.id,
    required this.seasonId,
    required this.componentId,
    required this.componentName,
    required this.status,
    this.assigned = false,
  });

  factory ElectiveSelection.fromJson(Map<String, dynamic> json) {
    final component = json['component'];
    return ElectiveSelection(
      id: json['id'] as String,
      seasonId: json['seasonId'] as String,
      componentId: json['componentId'] as String,
      componentName: component is Map
          ? component['name'] as String? ?? 'Дисципліна'
          : 'Дисципліна',
      status: SelectionStatus.fromApi(json['status']),
      assigned: json['method'] == 'ASSIGNED',
    );
  }

  final String id;
  final String seasonId;
  final String componentId;
  final String componentName;
  final SelectionStatus status;

  /// Призначено адміністрацією (наказ), а не обрано самостійно.
  final bool assigned;
}

/// Блок разом із моїм вибором і тим, що з ним можна зробити.
class ElectiveBlockView {
  const ElectiveBlockView(this.season, this.selection);

  final ElectiveSeason season;
  final ElectiveSelection? selection;

  /// Можна обрати варіант (немає вибору, вікно відкрите).
  bool get canPick => selection == null && season.status.canSelect;

  /// Можна змінити: скасувати (лише OPEN) і обрати інше. Підтверджений або
  /// призначений адміністрацією вибір не змінюється.
  bool get canChange =>
      selection != null &&
      selection!.status == SelectionStatus.pending &&
      !selection!.assigned &&
      season.status.canCancel;

  static List<ElectiveBlockView> combine(
    List<ElectiveSeason> seasons,
    List<ElectiveSelection> selections,
  ) => [
    for (final s in seasons)
      ElectiveBlockView(
        s,
        selections.where((x) => x.seasonId == s.id).firstOrNull,
      ),
  ];
}
