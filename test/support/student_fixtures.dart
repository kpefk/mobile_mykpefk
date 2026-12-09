// Відповіді бекенду для опитувань і вибіркових дисциплін студента
// (`src/surveys/dto/survey-response.dto.ts`, `src/electives`).

Map<String, dynamic> _q(
  String id,
  int order,
  String type,
  String text, {
  bool required = true,
  List<String> options = const [],
  int? min,
  int? max,
}) => {
  'id': id,
  'order': order,
  'text': text,
  'type': type,
  'required': required,
  'options': [
    for (var i = 0; i < options.length; i++)
      {'id': '$id-o$i', 'order': i, 'text': options[i]},
  ],
  'scaleMin': min,
  'scaleMax': max,
  'scaleMinLabel': min == null ? null : 'Зовсім ні',
  'scaleMaxLabel': max == null ? null : 'Дуже',
};

/// `GET /surveys/my` → `StudentSurveyDto` з усіма типами питань.
Map<String, dynamic> surveyFormJson() => {
  'id': 'sv-1',
  'title': 'Якість викладання',
  'description': 'Оцініть семестр',
  'isAnonymous': true,
  'closesAt': '2026-12-20T21:59:59.000Z',
  'completed': false,
  'questions': [
    _q('q1', 1, 'RATING', 'Загальна оцінка'),
    _q('q2', 2, 'SCALE', 'Наскільки зрозумілі пари?', min: 1, max: 5),
    _q('q3', 3, 'SINGLE_CHOICE', 'Формат занять', options: ['Очно', 'Онлайн']),
    _q('q4', 4, 'MULTI_CHOICE', 'Що покращити', options: ['Матеріали', 'Розклад', 'Аудиторії'], required: false),
    _q('q5', 5, 'DROPDOWN', 'Курс', options: ['1', '2', '3']),
    _q('q6', 6, 'TEXT', 'Улюблена дисципліна', required: false),
    _q('q7', 7, 'PARAGRAPH', 'Коментар', required: false),
  ],
};

/// `GET /surveys/my` для екранів: одне непройдене з питаннями, одне пройдене.
List<Map<String, dynamic>> mySurveysJson() => [
  surveyFormJson(),
  {
    'id': 'sv-2',
    'title': 'Їдальня',
    'description': null,
    'isAnonymous': false,
    'closesAt': null,
    'completed': true,
    'questions': <Object>[],
  },
];

Map<String, dynamic> _offering(String season, String id, String name,
        {bool higherEd = false, String? description}) =>
    {
      'id': 'of-$id',
      'seasonId': season,
      'componentId': id,
      'syllabusUrl': null,
      'isHigherEd': higherEd,
      'description': description,
      'createdAt': '2026-03-01T00:00:00.000Z',
      'updatedAt': '2026-03-01T00:00:00.000Z',
      'component': {
        'id': id,
        'name': name,
        'lectureHours': 30,
        'practicalHours': 30,
        'labHours': null,
        'terms': [
          {'id': 't-$id-3', 'semesterNumber': 3, 'ects': '3.5', 'hours': 105, 'controlForm': 'GRADED_CREDIT'},
          {'id': 't-$id-4', 'semesterNumber': 4, 'ects': '3', 'hours': 90, 'controlForm': 'CREDIT'},
        ],
      },
    };

/// `GET /electives/my-blocks?academicYear=2026-2027`.
List<Map<String, dynamic>> electiveBlocksJson() => [
  {
    'id': 'season-open',
    'blockId': 'b-4',
    'academicYear': '2026-2027',
    'catalogStatus': 'OPEN',
    'electiveSeasonId': null,
    'createdAt': '2026-03-01T00:00:00.000Z',
    'updatedAt': '2026-03-01T00:00:00.000Z',
    'block': {
      'id': 'b-4',
      'name': 'Блок вільного вибору 4 семестр',
      'semesterNumber': 4,
      'minSelections': 1,
      'maxSelections': 1,
    },
    'offerings': [
      _offering('season-open', 'cc-design', 'Вебдизайн', description: 'Figma і верстка'),
      _offering('season-open', 'cc-mobile', 'Мобільна розробка'),
      _offering('season-open', 'cc-ai', 'Машинне навчання', higherEd: true),
    ],
  },
  {
    'id': 'season-closed',
    'blockId': 'b-3',
    'academicYear': '2026-2027',
    'catalogStatus': 'CLOSED',
    'electiveSeasonId': null,
    'createdAt': '2026-03-01T00:00:00.000Z',
    'updatedAt': '2026-03-01T00:00:00.000Z',
    'block': {
      'id': 'b-3',
      'name': 'Блок вільного вибору 3 семестр',
      'semesterNumber': 3,
      'minSelections': 1,
      'maxSelections': 1,
    },
    'offerings': [_offering('season-closed', 'cc-history', 'Історія мистецтв')],
  },
];

/// `GET /electives/my-selections?academicYear=2026-2027`.
List<Map<String, dynamic>> electiveSelectionsJson() => [
  {
    'id': 'sel-1',
    'studentId': 's-koval',
    'seasonId': 'season-open',
    'componentId': 'cc-design',
    'academicYear': '2026-2027',
    'method': 'VOLUNTARY',
    'status': 'PENDING',
    'overrideReason': null,
    'submittedAt': '2026-04-02T10:00:00.000Z',
    'confirmedAt': null,
    'confirmedById': null,
    'season': {
      'id': 'season-open',
      'block': {'id': 'b-4', 'name': 'Блок вільного вибору 4 семестр', 'semesterNumber': 4},
    },
    'component': {'id': 'cc-design', 'name': 'Вебдизайн', 'terms': <Object>[]},
  },
];
