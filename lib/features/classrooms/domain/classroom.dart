/// Навчальні кабінети — `GET /classrooms`, `/classrooms/:id`,
/// `/classrooms/my` (`Classroom` + `teacher` у `schema.prisma`).
library;

/// `ClassroomType`.
enum ClassroomKind {
  lecture('LECTURE', 'Лекційна'),
  practice('PRACTICE', 'Для практичних і семінарів'),
  lab('LAB', 'Лабораторія'),
  computer('COMPUTER', 'Комп\'ютерний клас'),
  sports('SPORTS', 'Спортивна зала'),
  other('OTHER', 'Універсальна');

  const ClassroomKind(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ClassroomKind? fromApi(Object? v) =>
      values.where((k) => k.apiValue == v).firstOrNull;
}

class Classroom {
  const Classroom({
    required this.id,
    required this.number,
    required this.name,
    this.capacity,
    this.kind,
    this.headName,
    this.headPosition,
    this.photoIds = const [],
    this.passportFileId,
    this.passportUrl,
  });

  factory Classroom.fromJson(Map<String, dynamic> json) {
    final teacher = json['teacher'];
    String? head;
    if (teacher is Map) {
      head = [
        teacher['lastName'],
        teacher['firstName'],
        teacher['middleName'],
      ].whereType<String>().where((p) => p.isNotEmpty).join(' ');
      if (head.isEmpty) head = null;
    }
    final photos = [
      for (final p
          in (json['photos'] is List ? json['photos'] as List : const []))
        if (p is Map && p['googleFileId'] is String)
          (p['googleFileId'] as String, (p['order'] as num?)?.toInt() ?? 0),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    return Classroom(
      id: json['id'] as String,
      number: json['number'].toString(),
      name: json['name'] as String? ?? '',
      capacity: (json['capacity'] as num?)?.toInt(),
      kind: ClassroomKind.fromApi(json['type']),
      headName: head,
      headPosition: teacher is Map ? teacher['positionName'] as String? : null,
      photoIds: [for (final p in photos) p.$1],
      passportFileId: _nonEmpty(json['passportGoogleFileId']),
      passportUrl: _nonEmpty(json['passportUrl']),
    );
  }

  final String id;

  /// `№6а`, `305`.
  final String number;
  final String name;
  final int? capacity;
  final ClassroomKind? kind;

  /// Завідувач кабінету.
  final String? headName;
  final String? headPosition;

  /// Google Drive file id фото (до 4) у порядку показу.
  final List<String> photoIds;

  /// Паспорт кабінету (PDF) на Google Drive (`passportGoogleFileId`).
  final String? passportFileId;

  /// Посилання на паспорт, яке зберіг бекенд (`passportUrl`; його ж
  /// відкриває вебкабінет).
  final String? passportUrl;

  bool get hasPassport => passportFileId != null || passportUrl != null;

  /// Куди вести за паспортом: збережене `passportUrl` (http/https), а якщо
  /// його немає — публічний проксі бекенду
  /// `GET /classrooms/passport/:googleFileId` (`@Public()`, без сесії).
  Uri? passportUri(String apiUrl) {
    final saved = passportUrl == null ? null : Uri.tryParse(passportUrl!);
    if (saved != null && (saved.isScheme('https') || saved.isScheme('http'))) {
      return saved;
    }
    final fileId = passportFileId;
    if (fileId == null) return null;
    return Uri.parse(
      '$apiUrl/classrooms/passport/${Uri.encodeComponent(fileId)}',
    );
  }

  static String? _nonEmpty(Object? v) =>
      v is String && v.trim().isNotEmpty ? v.trim() : null;

  /// `Ауд. 305` / `Ауд. №6а`.
  String get title => 'Ауд. $number';
}
