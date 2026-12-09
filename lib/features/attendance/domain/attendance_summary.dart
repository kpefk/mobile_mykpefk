import '../../grades/domain/my_journal.dart';

/// Відвідуваність однієї дисципліни.
class DisciplineAttendance {
  const DisciplineAttendance({
    required this.subjectName,
    required this.percent,
    required this.missed,
  });

  final String subjectName;
  final int percent;
  final int missed;

  /// Нижче 75 % — ризик (поріг сповіщення бекенду).
  bool get atRisk => percent < AttendanceSummary.riskThreshold;
}

/// Зведена відвідуваність семестру, обчислена з `my-journal` (`stats`).
class AttendanceSummary {
  const AttendanceSummary({
    required this.percent,
    required this.missed,
    required this.disciplines,
  });

  static const riskThreshold = 75;

  factory AttendanceSummary.of(Iterable<JournalDiscipline> list) {
    var attended = 0;
    var marked = 0;
    var missed = 0;
    final rows = <DisciplineAttendance>[];
    for (final d in list) {
      final p = d.attendancePercent;
      if (p == null) continue;
      attended += d.stats.present + d.stats.late;
      marked += d.stats.marked;
      missed += d.stats.missed;
      rows.add(
        DisciplineAttendance(
          subjectName: d.subjectName,
          percent: p,
          missed: d.stats.missed,
        ),
      );
    }
    rows.sort((a, b) => a.percent.compareTo(b.percent));
    return AttendanceSummary(
      percent: marked == 0 ? null : (attended * 100 / marked).round(),
      missed: missed,
      disciplines: rows,
    );
  }

  /// `null` — відміток у семестрі ще немає.
  final int? percent;
  final int missed;

  /// Від найнижчої відвідуваності до найвищої.
  final List<DisciplineAttendance> disciplines;

  bool get atRisk => percent != null && percent! < riskThreshold;
}
