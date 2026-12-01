import '../../focus/domain/focus_session.dart';

/// Local calendar day (midnight) of a UTC instant on this device.
DateTime localDay(DateTime t) {
  final l = t.toLocal();
  return DateTime(l.year, l.month, l.day);
}

/// Whole-day index that ignores daylight-saving hour changes.
int dayIndex(DateTime localDate) =>
    DateTime.utc(
      localDate.year,
      localDate.month,
      localDate.day,
    ).millisecondsSinceEpoch ~/
    86400000;

class DaySummary {
  const DaySummary({
    required this.day,
    required this.completedCount,
    required this.focusSeconds,
  });

  final DateTime day;
  final int completedCount;
  final int focusSeconds;

  int get focusMinutes => focusSeconds ~/ 60;
}

/// Derived entirely from finished sessions: nothing is counted twice because
/// nothing is stored twice. Real focus time includes sessions ended early.
class ProgressSummary {
  const ProgressSummary(this.days);

  final List<DaySummary> days;

  factory ProgressSummary.build(
    List<FocusSession> finished,
    DateTime today, {
    int dayCount = 7,
  }) {
    final seen = <String>{};
    final counts = <int, int>{};
    final seconds = <int, int>{};
    for (final s in finished) {
      if (!seen.add(s.id)) {
        continue;
      }
      final idx = dayIndex(localDay(s.endedAt ?? s.startedAt));
      if (s.state == SessionState.completed) {
        counts[idx] = (counts[idx] ?? 0) + 1;
      }
      seconds[idx] = (seconds[idx] ?? 0) + s.actualSeconds;
    }
    final base = DateTime(today.year, today.month, today.day);
    final days = List<DaySummary>.generate(dayCount, (i) {
      final d = DateTime(base.year, base.month, base.day - (dayCount - 1 - i));
      final idx = dayIndex(d);
      return DaySummary(
        day: d,
        completedCount: counts[idx] ?? 0,
        focusSeconds: seconds[idx] ?? 0,
      );
    });
    return ProgressSummary(days);
  }

  DaySummary get today => days.last;
  int get totalCompleted => days.fold(0, (a, d) => a + d.completedCount);
  int get totalFocusMinutes => days.fold(0, (a, d) => a + d.focusSeconds) ~/ 60;
  int get maxDayMinutes =>
      days.fold(0, (a, d) => d.focusMinutes > a ? d.focusMinutes : a);
}
