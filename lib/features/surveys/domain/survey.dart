/// Опитування студента — `GET /surveys/my` (`StudentSurveyDto`) і
/// `POST /surveys/:id/submit` (`SubmitSurveyDto`) у `src/surveys`.
library;

/// `SurveyQuestionType`.
enum QuestionType {
  /// Зірки 1…5.
  rating,

  /// Коротка відповідь.
  text,

  /// Абзац.
  paragraph,
  singleChoice,
  multiChoice,
  dropdown,

  /// Лінійна шкала scaleMin…scaleMax.
  scale,
  unknown;

  static QuestionType fromApi(Object? v) => switch (v) {
    'RATING' => rating,
    'TEXT' => text,
    'PARAGRAPH' => paragraph,
    'SINGLE_CHOICE' => singleChoice,
    'MULTI_CHOICE' => multiChoice,
    'DROPDOWN' => dropdown,
    'SCALE' => scale,
    _ => unknown,
  };

  bool get isChoice => this == singleChoice || this == multiChoice || this == dropdown;
  bool get isText => this == text || this == paragraph;
  bool get isNumeric => this == rating || this == scale;
}

/// Межі бекенду (`surveys.constants.ts`).
abstract final class SurveyLimits {
  static const ratingMax = 5;
  static const textMaxLength = 2000;
}

class SurveyOption {
  const SurveyOption({required this.id, required this.text});

  factory SurveyOption.fromJson(Map<String, dynamic> json) =>
      SurveyOption(id: json['id'] as String, text: json['text'] as String? ?? '');

  final String id;
  final String text;
}

class SurveyQuestion {
  const SurveyQuestion({
    required this.id,
    required this.text,
    required this.type,
    this.required = false,
    this.options = const [],
    this.scaleMin,
    this.scaleMax,
    this.scaleMinLabel,
    this.scaleMaxLabel,
  });

  factory SurveyQuestion.fromJson(Map<String, dynamic> json) => SurveyQuestion(
    id: json['id'] as String,
    text: json['text'] as String? ?? '',
    type: QuestionType.fromApi(json['type']),
    required: json['required'] == true,
    options: [
      for (final o in (json['options'] as List? ?? const []))
        SurveyOption.fromJson(Map<String, dynamic>.from(o as Map)),
    ],
    scaleMin: (json['scaleMin'] as num?)?.toInt(),
    scaleMax: (json['scaleMax'] as num?)?.toInt(),
    scaleMinLabel: json['scaleMinLabel'] as String?,
    scaleMaxLabel: json['scaleMaxLabel'] as String?,
  );

  final String id;
  final String text;
  final QuestionType type;
  final bool required;
  final List<SurveyOption> options;
  final int? scaleMin;
  final int? scaleMax;
  final String? scaleMinLabel;
  final String? scaleMaxLabel;

  /// Допустимі значення для RATING (1…5) і SCALE (типово 1…10, як у
  /// `validateAnswer`).
  (int, int) get range => type == QuestionType.rating
      ? (1, SurveyLimits.ratingMax)
      : (scaleMin ?? 1, scaleMax ?? 10);
}

class Survey {
  const Survey({
    required this.id,
    required this.title,
    this.description,
    this.isAnonymous = false,
    this.closesAt,
    this.completed = false,
    this.questions = const [],
  });

  factory Survey.fromJson(Map<String, dynamic> json) => Survey(
    id: json['id'] as String,
    title: json['title'] as String? ?? 'Опитування',
    description: (json['description'] as String?)?.trim().isNotEmpty == true
        ? (json['description'] as String).trim()
        : null,
    isAnonymous: json['isAnonymous'] == true,
    closesAt: json['closesAt'] is String
        ? DateTime.tryParse(json['closesAt'] as String)?.toLocal()
        : null,
    completed: json['completed'] == true,
    questions: [
      for (final q in (json['questions'] as List? ?? const []))
        SurveyQuestion.fromJson(Map<String, dynamic>.from(q as Map)),
    ],
  );

  final String id;
  final String title;
  final String? description;
  final bool isAnonymous;
  final DateTime? closesAt;
  final bool completed;
  final List<SurveyQuestion> questions;
}

/// Відповідь на одне питання (порожня — питання пропущено).
class SurveyAnswer {
  const SurveyAnswer({this.value, this.optionIds = const {}, this.text = ''});

  /// RATING / SCALE.
  final int? value;

  /// SINGLE_CHOICE / DROPDOWN (один) або MULTI_CHOICE.
  final Set<String> optionIds;

  /// TEXT / PARAGRAPH.
  final String text;

  bool isEmptyFor(QuestionType type) => switch (type) {
    _ when type.isNumeric => value == null,
    _ when type.isChoice => optionIds.isEmpty,
    _ when type.isText => text.trim().isEmpty,
    _ => true,
  };
}

/// Чернетка відповідей: перевірка за правилами `SurveysService.submit` і
/// тіло запиту. Необов'язкові пропущені питання не надсилаються.
class SurveyDraft {
  const SurveyDraft(this.survey, [this.answers = const {}]);

  final Survey survey;

  /// questionId → відповідь.
  final Map<String, SurveyAnswer> answers;

  SurveyDraft withAnswer(String questionId, SurveyAnswer a) =>
      SurveyDraft(survey, {...answers, questionId: a});

  SurveyAnswer answerOf(String questionId) =>
      answers[questionId] ?? const SurveyAnswer();

  /// Помилка для питання або `null`.
  String? errorFor(SurveyQuestion q) {
    final a = answerOf(q.id);
    if (q.type == QuestionType.unknown) return null;
    if (a.isEmptyFor(q.type)) return q.required ? 'Обовʼязкове питання' : null;
    if (q.type.isNumeric) {
      final (min, max) = q.range;
      if (a.value! < min || a.value! > max) return 'Оберіть від $min до $max';
    }
    if (q.type.isChoice) {
      final valid = {for (final o in q.options) o.id};
      if (!a.optionIds.every(valid.contains)) return 'Оберіть варіант зі списку';
      if (q.type != QuestionType.multiChoice && a.optionIds.length != 1) {
        return 'Оберіть один варіант';
      }
    }
    if (q.type.isText && a.text.trim().length > SurveyLimits.textMaxLength) {
      return 'Не більше ${SurveyLimits.textMaxLength} символів';
    }
    return null;
  }

  /// questionId → помилка для всіх питань із помилками.
  Map<String, String> validate() => {
    for (final q in survey.questions) q.id: ?errorFor(q),
  };

  /// Скільки обовʼязкових питань уже має відповідь (для прогресу).
  int get answeredCount => survey.questions
      .where((q) => !answerOf(q.id).isEmptyFor(q.type))
      .length;

  /// `{ answers: [{ questionId, ratingValue | selectedOptionIds | textValue }] }`.
  Map<String, dynamic> toJson() => {
    'answers': [
      for (final q in survey.questions)
        if (q.type != QuestionType.unknown &&
            !answerOf(q.id).isEmptyFor(q.type))
          {
            'questionId': q.id,
            if (q.type.isNumeric) 'ratingValue': answerOf(q.id).value,
            if (q.type.isChoice)
              'selectedOptionIds': [
                // У порядку варіантів, а не натискань.
                for (final o in q.options)
                  if (answerOf(q.id).optionIds.contains(o.id)) o.id,
              ],
            if (q.type.isText) 'textValue': answerOf(q.id).text.trim(),
          },
    ],
  };
}
