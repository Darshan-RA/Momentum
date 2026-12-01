import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../features/home/home_screen.dart';
import '../../features/progress/presentation/progress_screen.dart';
import '../../features/rooms/presentation/rooms_screen.dart';
import '../../features/study/control_screen.dart';
import '../../features/study/study_screen.dart';
import '../../features/tasks/presentation/task_list_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  void _tasks() => Navigator.of(
    context,
  ).push<void>(MaterialPageRoute(builder: (_) => const TaskListScreen()));

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return ListenableBuilder(
      listenable: deps.auth,
      builder: (context, _) {
        final hasRooms = deps.rooms != null && deps.auth.user != null;
        return Scaffold(
          body: IndexedStack(
            index: _index,
            children: [
              HomeScreen(
                onOpenTasks: _tasks,
                onOpenSection: (i) => setState(() => _index = i),
              ),
              const StudyScreen(),
              const ProgressScreen(),
              if (hasRooms)
                const RoomsScreen()
              else
                SoloRoomsScreen(onStart: () => setState(() => _index = 1)),
              const ControlScreen(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            animationDuration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 230),
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book_rounded),
                label: 'Study',
              ),
              NavigationDestination(
                icon: Icon(Icons.insights_outlined),
                selectedIcon: Icon(Icons.insights_rounded),
                label: 'Progress',
              ),
              NavigationDestination(
                icon: Icon(Icons.groups_outlined),
                selectedIcon: Icon(Icons.groups_rounded),
                label: 'Rooms',
              ),
              NavigationDestination(
                icon: Icon(Icons.shield_outlined),
                selectedIcon: Icon(Icons.shield_rounded),
                label: 'Control',
              ),
            ],
          ),
        );
      },
    );
  }
}
