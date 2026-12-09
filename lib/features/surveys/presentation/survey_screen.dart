import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/form_screen.dart';
import '../../../core/widgets/state_views.dart';
import '../application/surveys_providers.dart';
import '../data/surveys_repository.dart';
import '../domain/survey.dart';
import 'survey_question_field.dart';

/// Проходження опитування (`/surveys/:id`): питання за типами, перевірка
/// обовʼязкових, `POST /surveys/:id/submit`, екран подяки. Пройдене
/// опитування повторно не відкривається (бекенд дозволяє один раз).
class SurveyScreen extends ConsumerStatefulWidget {
  const SurveyScreen({super.key, required this.surveyId});

  final String surveyId;

  @override
  ConsumerState<SurveyScreen> createState() => _SurveyScreenState();
}

class _SurveyScreenState extends ConsumerState<SurveyScreen> {
  SurveyDraft? _draft;
  Map<String, String> _errors = const {};
  String? _formError;
  bool _sending = false;
  bool _sent = false;

  void _back() => backOrGo(context, Routes.surveys);

  Future<void> _submit(SurveyDraft draft) async {
    final errors = draft.validate();
    setState(() {
      _errors = errors;
      _formError = errors.isEmpty
          ? null
          : 'Перевірте відповіді: ${errors.length} '
                '${errors.length == 1 ? 'питання потребує' : 'питань потребують'} уваги.';
    });
    if (errors.isNotEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    try {
      await ref.read(surveysRepositoryProvider).submit(draft.survey.id, draft.toJson());
      ref.invalidate(pendingSurveysProvider);
      if (mounted) setState(() => _sent = true);
    } on Object catch (e) {
      if (mounted) setState(() => _formError = errorMessageOf(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_sent) {
      return FormScreen(
        onBack: () {
          ref.invalidate(mySurveysProvider);
          _back();
        },
        topPadding: 120,
        gap: AppSpace.s5,
        content: const [
          IconTile(icon: LucideIcons.check, large: true, success: true),
          ScreenHeading(
            title: 'Дякуємо!',
            description: Text('Ваші відповіді збережено.'),
          ),
        ],
        footer: [
          AppButton(
            label: 'До опитувань',
            onPressed: () {
              ref.invalidate(mySurveysProvider);
              _back();
            },
          ),
        ],
      );
    }

    final survey = ref.watch(surveyProvider(widget.surveyId));
    return survey.when(
      loading: () => Scaffold(
        appBar: TopBar(title: 'Опитування', onBack: _back),
        body: const LoadingView(),
      ),
      error: (e, _) => Scaffold(
        appBar: TopBar(title: 'Опитування', onBack: _back),
        body: Center(
          child: MessageView.error(
            e,
            onRetry: () => ref.invalidate(mySurveysProvider),
          ),
        ),
      ),
      data: (s) {
        if (s == null || s.completed) {
          return Scaffold(
            appBar: TopBar(title: 'Опитування', onBack: _back),
            body: Center(
              child: MessageView(
                icon: s == null ? LucideIcons.calendarX : LucideIcons.circleCheck,
                title: s == null ? 'Опитування недоступне' : 'Ви вже пройшли це опитування',
                message: s == null
                    ? 'Можливо, його вже закрили.'
                    : 'Відповісти можна лише один раз. Дякуємо!',
              ),
            ),
          );
        }
        final draft = _draft ??= SurveyDraft(s);
        return _form(context, draft);
      },
    );
  }

  Widget _form(BuildContext context, SurveyDraft draft) {
    final c = context.colors;
    final s = draft.survey;
    return FormScreen(
      onBack: _back,
      content: [
        ScreenHeading(
          title: s.title,
          description: s.description == null ? null : Text(s.description!),
        ),
        if (s.isAnonymous)
          const AppAlert(
            message: 'Опитування анонімне: відповіді не пов\'язуються з вашим '
                'профілем.',
          ),
        Text(
          'Відповідей: ${draft.answeredCount} з ${s.questions.length}. '
          '* — обовʼязкові питання.',
          style: AppText.caption.copyWith(color: c.mutedForeground),
        ),
        for (var i = 0; i < s.questions.length; i++)
          SurveyQuestionField(
            key: ValueKey(s.questions[i].id),
            index: i + 1,
            question: s.questions[i],
            answer: draft.answerOf(s.questions[i].id),
            error: _errors[s.questions[i].id],
            enabled: !_sending,
            onChanged: (a) => setState(() {
              _draft = draft.withAnswer(s.questions[i].id, a);
              if (_errors.containsKey(s.questions[i].id)) {
                _errors = {..._errors}..remove(s.questions[i].id);
              }
            }),
          ),
        if (_formError != null)
          AppAlert(message: _formError!, tone: AppAlertTone.error),
      ],
      footer: [
        AppButton(
          label: 'Надіслати відповіді',
          loading: _sending,
          onPressed: _sending ? null : () => _submit(draft),
        ),
      ],
    );
  }
}
