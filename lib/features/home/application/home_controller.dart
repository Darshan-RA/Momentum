import 'package:flutter/foundation.dart';

import '../../../core/time/clock.dart';
import '../../settings/profile_controller.dart';
import '../../tasks/application/task_controller.dart';
import '../../tasks/domain/task.dart';

/// Aggregates what the dashboard needs. No fake metrics: only real data.
class HomeController extends ChangeNotifier {
  HomeController({
    required TaskController tasks,
    required ProfileController profile,
    required Clock clock,
  }) : _tasks = tasks,
       _profile = profile,
       _clock = clock {
    _tasks.addListener(notifyListeners);
    _profile.addListener(notifyListeners);
  }

  final TaskController _tasks;
  final ProfileController _profile;
  final Clock _clock;
  String? _selectedTaskId;

  String get greeting {
    final hour = _clock.now().hour;
    if (hour < 12) {
      return 'Good morning';
    }
    if (hour < 18) {
      return 'Good afternoon';
    }
    return 'Good evening';
  }

  LoadStatus get status => _tasks.status;
  int get dailyTargetMinutes => _profile.profile.dailyTargetMinutes;

  List<Task> get openTasks => _tasks.openTasks;
  bool get hasOpenTasks => openTasks.isNotEmpty;
  List<Task> get upNext => openTasks.take(3).toList();

  /// Null when nothing is selected or the selected task is no longer open.
  Task? get selectedTask {
    for (final t in openTasks) {
      if (t.id == _selectedTaskId) {
        return t;
      }
    }
    return null;
  }

  void selectTask(String? id) {
    _selectedTaskId = id;
    notifyListeners();
  }

  @override
  void dispose() {
    _tasks.removeListener(notifyListeners);
    _profile.removeListener(notifyListeners);
    super.dispose();
  }
}
