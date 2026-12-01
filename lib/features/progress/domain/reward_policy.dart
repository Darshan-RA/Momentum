import '../../focus/domain/focus_session.dart';
import 'progress_summary.dart';

enum Milestone { firstStep, consistencyBuilder, deepFocus, comeback }

extension MilestoneText on Milestone {
  String get title {
    switch (this) {
      case Milestone.firstStep:
        return 'First Step';
      case Milestone.consistencyBuilder:
        return 'Consistency Builder';
      case Milestone.deepFocus:
        return 'Deep Focus';
      case Milestone.comeback:
        return 'Comeback';
    }
  }

  String get description {
    switch (this) {
      case Milestone.firstStep:
        return 'You completed your first session.';
      case Milestone.consistencyBuilder:
        return '3 completed sessions in the last 7 days.';
      case Milestone.deepFocus:
        return 'You completed a session of 50 minutes or more.';
      case Milestone.comeback:
        return 'You returned after a few days away. That takes courage.';
    }
  }
}

/// Transparent, optional, and never punitive. Points are derived from
/// completed session ids, so a session can only ever count once.
class RewardPolicy {
  RewardPolicy._();

  static const int pointsPerSession = 10;

  static List<FocusSession> _completed(List<FocusSession> finished) {
    final seen = <String>{};
    final list =
        finished
            .where((s) => s.state == SessionState.completed && seen.add(s.id))
            .toList()
          ..sort(
            (a, b) =>
                (a.endedAt ?? a.startedAt).compareTo(b.endedAt ?? b.startedAt),
          );
    return list;
  }

  static int points(List<FocusSession> finished) =>
      _completed(finished).length * pointsPerSession;

  /// Consecutive days with a completed session, counting back from today (or
  /// yesterday, so a streak is not "lost" before the day is over).
  static int currentStreak(List<FocusSession> finished, DateTime today) {
    final days = _completed(
      finished,
    ).map((s) => dayIndex(localDay(s.endedAt ?? s.startedAt))).toSet();
    var idx = dayIndex(DateTime(today.year, today.month, today.day));
    if (!days.contains(idx)) {
      idx -= 1;
    }
    var streak = 0;
    while (days.contains(idx)) {
      streak++;
      idx--;
    }
    return streak;
  }

  static List<Milestone> earned(List<FocusSession> finished, DateTime today) {
    final done = _completed(finished);
    final result = <Milestone>[];
    if (done.isNotEmpty) {
      result.add(Milestone.firstStep);
    }
    final todayIdx = dayIndex(DateTime(today.year, today.month, today.day));
    final recent = done
        .where(
          (s) => todayIdx - dayIndex(localDay(s.endedAt ?? s.startedAt)) <= 6,
        )
        .length;
    if (recent >= 3) {
      result.add(Milestone.consistencyBuilder);
    }
    if (done.any((s) => s.plannedSeconds >= 50 * 60)) {
      result.add(Milestone.deepFocus);
    }
    for (var i = 1; i < done.length; i++) {
      final gap =
          dayIndex(localDay(done[i].endedAt ?? done[i].startedAt)) -
          dayIndex(localDay(done[i - 1].endedAt ?? done[i - 1].startedAt));
      if (gap >= 3) {
        result.add(Milestone.comeback);
        break;
      }
    }
    return result;
  }
}
