import 'package:flutter/foundation.dart';

import '../../../core/time/clock.dart';
import '../../focus/domain/focus_session.dart';
import '../../focus/domain/reflection.dart';
import '../../focus/domain/session_repository.dart';
import '../domain/progress_summary.dart';
import '../domain/reward_policy.dart';

class ProgressController extends ChangeNotifier {
  ProgressController({required SessionRepository repo, required Clock clock})
    : _repo = repo,
      _clock = clock;

  final SessionRepository _repo;
  final Clock _clock;

  List<FocusSession> _finished = const [];
  bool loaded = false;

  DateTime get _today => _clock.now();

  Future<void> refresh() async {
    try {
      _finished = await _repo.finishedSessions();
      loaded = true;
    } catch (e) {
      debugPrint('Progress refresh failed: $e');
    }
    notifyListeners();
  }

  ProgressSummary get summary => ProgressSummary.build(_finished, _today);
  ProgressSummary get month =>
      ProgressSummary.build(_finished, _today, dayCount: 28);
  List<FocusSession> get history => List.unmodifiable(_finished.reversed);

  Future<Reflection?> reflectionFor(String sessionId) =>
      _repo.reflectionFor(sessionId);

  int get averageMinutes => _finished.isEmpty
      ? 0
      : (_finished.fold<int>(0, (sum, session) => sum + session.actualSeconds) /
                _finished.length /
                60)
            .round();

  int get completionPercent => _finished.isEmpty
      ? 0
      : (100 *
                _finished
                    .where((session) => session.state == SessionState.completed)
                    .length /
                _finished.length)
            .round();

  String? get bestFocusWindow {
    final seconds = List<int>.filled(12, 0);
    for (final session in _finished) {
      seconds[session.startedAt.toLocal().hour ~/ 2] += session.actualSeconds;
    }
    if (seconds.every((value) => value == 0)) return null;
    final hour = seconds.indexOf(seconds.reduce((a, b) => a > b ? a : b)) * 2;
    String label(int value) =>
        '${value % 12 == 0 ? 12 : value % 12} ${value % 24 < 12 ? 'AM' : 'PM'}';
    return '${label(hour)}–${label((hour + 2) % 24)}';
  }

  ProgressSummary get previousWeek {
    final now = _today;
    return ProgressSummary.build(
      _finished,
      DateTime(now.year, now.month, now.day - 7),
    );
  }

  int get completedToday => summary.today.completedCount;
  int get todayFocusMinutes => summary.today.focusMinutes;
  int get points => RewardPolicy.points(_finished);
  int get streak => RewardPolicy.currentStreak(_finished, _today);
  List<Milestone> get milestones => RewardPolicy.earned(_finished, _today);
  bool get hasHistory => _finished.isNotEmpty;

  /// Whole local days since the last finished session (any kind), or null if none.
  int? get daysSinceLastSession {
    if (_finished.isEmpty) {
      return null;
    }
    var latest = 0;
    for (final s in _finished) {
      final idx = dayIndex(localDay(s.endedAt ?? s.startedAt));
      if (idx > latest) {
        latest = idx;
      }
    }
    final now = _today;
    final gap = dayIndex(DateTime(now.year, now.month, now.day)) - latest;
    return gap < 0 ? 0 : gap;
  }

  /// How many of the last three finished sessions were ended early.
  int get recentEarlyEnds {
    final last = _finished.reversed.take(3);
    return last.where((s) => s.state == SessionState.endedEarly).length;
  }

  /// Long break after every fourth completed session today.
  bool get longBreakDue => completedToday > 0 && completedToday % 4 == 0;

  Future<bool> saveReflection({
    required String sessionId,
    String? feedback,
    String? note,
  }) async {
    try {
      final text = note?.trim();
      await _repo.saveReflection(
        Reflection(
          sessionId: sessionId,
          feedback: feedback,
          note: (text == null || text.isEmpty) ? null : text,
          createdAt: _clock.now().toUtc(),
        ),
      );
      return true;
    } catch (e) {
      debugPrint('Reflection save failed: $e');
      return false;
    }
  }
}
