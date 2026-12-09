import '../../../app/routes.dart';

/// Куди веде сповіщення (стрічка в застосунку і майбутній обробник push).
///
/// [data] — поле `data` сповіщення/push (`route` + ідентифікатори; див.
/// README «Сповіщення»). Повертає location для `context.go`, або `null`,
/// якщо маршрут невідомий — тоді лишаємося в центрі сповіщень.
String? routeForNotification(Map<String, String> data) {
  final route = data['route'];
  final date = _validDate(data['date']);
  switch (route) {
    case Routes.schedule:
      if (date == null) return Routes.schedule;
      final entry = data['entryId'];
      return Uri(
        path: Routes.schedule,
        queryParameters: {
          'date': date,
          if (entry != null && entry.isNotEmpty) 'entry': entry,
        },
      ).toString();
    case Routes.journal:
      return date == null ? Routes.journal : '${Routes.journal}?date=$date';
    case Routes.surveys:
      // `SURVEY_NEW`: { route: '/surveys', surveyId } — одразу до форми.
      final id = data['surveyId'];
      return id != null && RegExp(r'^[A-Za-z0-9-]{1,64}$').hasMatch(id)
          ? Routes.survey(id)
          : Routes.surveys;
    case Routes.attendance:
    case Routes.groupAttendance:
    case Routes.securitySettings:
      return route;
    default:
      return null;
  }
}

String? _validDate(String? v) =>
    v != null && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v) ? v : null;
