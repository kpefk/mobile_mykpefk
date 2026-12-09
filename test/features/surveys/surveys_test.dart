import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mobile_mykpefk/app/router.dart';
import 'package:mobile_mykpefk/app/routes.dart';
import 'package:mobile_mykpefk/core/widgets/filter_chip.dart';
import 'package:mobile_mykpefk/features/surveys/domain/survey.dart';

import '../../support/fakes.dart';
import '../../support/pump.dart';
import '../../support/student_fixtures.dart';

void main() {
  setUpAll(() => initializeDateFormatting('uk'));

  group('модель (StudentSurveyDto, SubmitSurveyDto)', () {
    final survey = Survey.fromJson(surveyFormJson());
    String opt(String q, int i) => '$q-o$i';

    test('розбір типів і шкали', () {
      expect(survey.isAnonymous, isTrue);
      expect(survey.questions.map((q) => q.type), [
        QuestionType.rating,
        QuestionType.scale,
        QuestionType.singleChoice,
        QuestionType.multiChoice,
        QuestionType.dropdown,
        QuestionType.text,
        QuestionType.paragraph,
      ]);
      expect(survey.questions[0].range, (1, 5));
      expect(survey.questions[1].range, (1, 5));
      expect(
        SurveyQuestion.fromJson({'id': 'x', 'type': 'SCALE'}).range,
        (1, 10),
      );
      expect(QuestionType.fromApi('YES_NO'), QuestionType.unknown);
    });

    test('перевірка обовʼязкових і меж', () {
      var d = SurveyDraft(survey);
      expect(d.validate().keys, ['q1', 'q2', 'q3', 'q5']);
      d = d
          .withAnswer('q1', const SurveyAnswer(value: 6))
          .withAnswer('q2', const SurveyAnswer(value: 3))
          .withAnswer('q3', SurveyAnswer(optionIds: {opt('q3', 0), opt('q3', 1)}))
          .withAnswer('q5', const SurveyAnswer(optionIds: {'чужий'}));
      expect(d.validate(), {
        'q1': 'Оберіть від 1 до 5',
        'q3': 'Оберіть один варіант',
        'q5': 'Оберіть варіант зі списку',
      });
      d = d.withAnswer(
        'q7',
        SurveyAnswer(text: 'x' * (SurveyLimits.textMaxLength + 1)),
      );
      expect(d.validate()['q7'], isNotNull);
    });

    test('тіло запиту без пропущених необовʼязкових', () {
      final d = SurveyDraft(survey)
          .withAnswer('q1', const SurveyAnswer(value: 4))
          .withAnswer('q2', const SurveyAnswer(value: 5))
          .withAnswer('q3', SurveyAnswer(optionIds: {opt('q3', 1)}))
          .withAnswer('q4', SurveyAnswer(optionIds: {opt('q4', 2), opt('q4', 0)}))
          .withAnswer('q5', SurveyAnswer(optionIds: {opt('q5', 0)}))
          .withAnswer('q6', const SurveyAnswer(text: '  '))
          .withAnswer('q7', const SurveyAnswer(text: ' Дякую '));
      expect(d.validate(), isEmpty);
      expect(d.answeredCount, 6);
      expect(d.toJson(), {
        'answers': [
          {'questionId': 'q1', 'ratingValue': 4},
          {'questionId': 'q2', 'ratingValue': 5},
          {'questionId': 'q3', 'selectedOptionIds': [opt('q3', 1)]},
          {'questionId': 'q4', 'selectedOptionIds': [opt('q4', 0), opt('q4', 2)]},
          {'questionId': 'q5', 'selectedOptionIds': [opt('q5', 0)]},
          {'questionId': 'q7', 'textValue': 'Дякую'},
        ],
      });
    });
  });

  group('екрани', () {
    Future<GoRouter> pump(
      WidgetTester tester,
      FakeSurveysRepository repo, {
      String initial = Routes.surveys,
    }) => pumpRoutes(
      tester,
      routes: [mainShellRoute(), ...officeRoutes()],
      initial: initial,
      overrides: fakeOverrides(surveys: repo),
    );

    testWidgets('список: непройдені й пройдені', (tester) async {
      await pump(tester, FakeSurveysRepository());
      expect(find.text('Потрібно пройти'), findsOneWidget);
      expect(find.text('Якість викладання'), findsOneWidget);
      expect(find.textContaining('7 питань'), findsOneWidget);
      expect(find.text('Пройдені'), findsOneWidget);
      expect(find.text('Пройдено'), findsOneWidget);
    });

    testWidgets('проходження: перевірка, відповіді, подяка', (tester) async {
      final repo = FakeSurveysRepository();
      await pump(tester, repo, initial: Routes.survey('sv-1'));
      expect(find.textContaining('анонімне'), findsOneWidget);

      Future<void> tapVisible(Finder f) async {
        await tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tapVisible(find.text('Надіслати відповіді'));
      expect(repo.submitted, isEmpty);
      expect(find.textContaining('4 питань потребують'), findsOneWidget);

      await tapVisible(find.byIcon(LucideIcons.star).at(3));
      await tapVisible(
        find.descendant(of: find.byType(AppFilterChip), matching: find.text('2')),
      );
      await tapVisible(find.text('Онлайн'));
      await tapVisible(find.text('Оберіть варіант'));
      await tester.tap(find.text('3').last);
      await tester.pumpAndSettle();
      await tapVisible(find.text('Надіслати відповіді'));

      expect(repo.submitted['sv-1'], {
        'answers': [
          {'questionId': 'q1', 'ratingValue': 4},
          {'questionId': 'q2', 'ratingValue': 2},
          {'questionId': 'q3', 'selectedOptionIds': ['q3-o1']},
          {'questionId': 'q5', 'selectedOptionIds': ['q5-o2']},
        ],
      });
      expect(find.text('Дякуємо!'), findsOneWidget);
      await tester.tap(find.text('До опитувань'));
      await tester.pumpAndSettle();
      expect(find.text('Ви пройшли всі відкриті опитування. Дякуємо!'), findsOneWidget);
    });

    testWidgets('пройдене опитування не відкривається повторно', (tester) async {
      await pump(tester, FakeSurveysRepository(), initial: Routes.survey('sv-2'));
      expect(find.text('Ви вже пройшли це опитування'), findsOneWidget);
    });
  });
}
