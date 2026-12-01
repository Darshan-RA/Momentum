import 'package:flutter/foundation.dart';

import '../../settings/profile_controller.dart';
import '../../tasks/application/task_controller.dart';
import '../domain/profile.dart';

/// Holds the onboarding draft in memory and saves once at the end,
/// so quitting halfway simply restarts onboarding next launch.
class OnboardingController extends ChangeNotifier {
  OnboardingController({
    required ProfileController profile,
    required TaskController tasks,
  }) : _profile = profile,
       _tasks = tasks;

  static const int maxSubjects = 3;
  static const List<int> targetOptions = [15, 30, 45, 60, 90];

  final ProfileController _profile;
  final TaskController _tasks;

  StudyGoal? _goal;
  final List<String> _subjects = [];
  int _target = 30;
  bool _busy = false;
  String? barrier;
  String focusWindow = 'Any time';
  int targetSessions = 2;

  void setPreferences({String? barrier, String? window, int? sessions}) {
    this.barrier = barrier ?? this.barrier;
    focusWindow = window ?? focusWindow;
    targetSessions = sessions ?? targetSessions;
    notifyListeners();
  }

  StudyGoal? get goal => _goal;
  List<String> get subjectTitles => List.unmodifiable(_subjects);
  int get dailyTargetMinutes => _target;
  bool get isBusy => _busy;

  void setGoal(StudyGoal goal) {
    _goal = goal;
    notifyListeners();
  }

  void setTarget(int minutes) {
    _target = minutes;
    notifyListeners();
  }

  /// Returns an error message, or null when the subject was added.
  String? addSubject(String raw) {
    final error = TaskController.validateSubjectTitle(raw);
    if (error != null) {
      return error;
    }
    final title = raw.trim();
    if (_subjects.length >= maxSubjects) {
      return 'You can add up to $maxSubjects subjects for now';
    }
    if (_subjects.any((s) => s.toLowerCase() == title.toLowerCase())) {
      return 'That subject is already added';
    }
    _subjects.add(title);
    notifyListeners();
    return null;
  }

  void removeSubject(String title) {
    _subjects.remove(title);
    notifyListeners();
  }

  /// Saves subjects and profile. Safe to retry after a failure.
  Future<bool> complete() async {
    if (_busy) {
      return false;
    }
    _busy = true;
    notifyListeners();
    var ok = true;
    for (final title in _subjects) {
      if (await _tasks.createSubject(title) == null) {
        ok = false;
        break;
      }
    }
    if (ok) {
      ok = await _profile.update(
        _profile.profile.copyWith(
          goal: _goal,
          dailyTargetMinutes: _target,
          onboardingComplete: true,
          focusBarrier: barrier,
          focusWindow: focusWindow,
          targetSessions: targetSessions,
        ),
      );
    }
    _busy = false;
    notifyListeners();
    return ok;
  }
}
