import 'package:flutter/material.dart';

import 'app.dart';
import 'app_dependencies.dart';
import 'data/local/app_database.dart';
import 'data/local/profile_store.dart';
import 'data/sync/local_sync_outbox.dart';
import 'features/focus/data/local_session_repository.dart';
import 'features/tasks/data/local_task_repository.dart';
import 'services/android_notification_service.dart';

/// Offline-first entry point. For accounts, sync and rooms use main_firebase.dart
/// (see docs/firebase_setup.md); this one needs no backend at all.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final db = await AppDatabase.open();
    late final AppDependencies deps;
    deps = AppDependencies(
      profileStore: SharedPreferencesProfileStore(),
      taskRepository: LocalTaskRepository(db),
      sessions: LocalSessionRepository(db),
      notifications: AndroidNotificationService(
        () => deps.profile.profile.remindersEnabled,
      ),
      syncOutbox: LocalSyncOutbox(db),
    );
    await deps.init();
    runApp(MomentumApp(deps: deps));
  } catch (e) {
    debugPrint('Startup failed: $e');
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Momentum could not open its storage. Please restart the app.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
