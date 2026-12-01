import 'package:flutter/material.dart';

import '../../app_dependencies.dart';
import '../../app_scope.dart';
import '../../core/widgets/focus_atmosphere.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/time/date_format.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/momentum_button.dart';
import '../../core/widgets/momentum_card.dart';
import '../../core/widgets/momentum_logo.dart';
import '../../core/widgets/subject_dot.dart';
import '../contract/presentation/contract_screen.dart';
import '../focus/domain/focus_session.dart';
import '../focus/focus_screen.dart';
import '../psychology/data/message_catalog.dart';
import '../recovery/domain/recovery_policy.dart';
import '../recovery/presentation/recovery_screen.dart';
import '../settings/settings_screen.dart';
import '../tasks/application/task_controller.dart';
import '../tasks/presentation/task_editor_screen.dart';
import '../tasks/presentation/task_picker.dart';
import 'application/home_controller.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onOpenTasks, this.onOpenSection});

  final VoidCallback? onOpenTasks;
  final ValueChanged<int>? onOpenSection;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.home, required this.mood});

  final HomeController home;
  final String? mood;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final message = switch (mood) {
      'Great' => 'Let’s turn that energy into momentum.',
      'Okay' => 'One focused session is enough to keep the rhythm.',
      'Tired' => 'We’ll make it easy. Just begin for 10 minutes.',
      'Stressed' => 'Let’s reduce the pressure. Choose one tiny task.',
      _ => 'Your momentum is waiting. Start with just 10 minutes.',
    };
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 360),
      builder: (_, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - value)),
          child: child,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            home.greeting,
            style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(message, style: text.bodyLarge),
        ],
      ),
    );
  }
}

class _MoodCheckIn extends StatelessWidget {
  const _MoodCheckIn({required this.selected, required this.onSelected});
  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('How was your day?', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final mood in const ['Great', 'Okay', 'Tired', 'Stressed'])
            ChoiceChip(
              avatar: Text(switch (mood) {
                'Great' => '✨',
                'Okay' => '🙂',
                'Tired' => '🌙',
                _ => '🌿',
              }),
              label: Text(mood),
              selected: selected == mood,
              onSelected: (_) => onSelected(mood),
            ),
        ],
      ),
    ],
  );
}

class _ExploreMomentum extends StatelessWidget {
  const _ExploreMomentum({required this.onOpen});
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    const items = [
      (
        'Focus Energy',
        'See your strongest focus window',
        Icons.bolt_rounded,
        2,
        DesignTokens.focus,
      ),
      (
        'Dopamine Map',
        'Watch your effort become a universe',
        Icons.auto_awesome_rounded,
        2,
        DesignTokens.dopamine,
      ),
      (
        'Focus Rooms',
        'Build momentum together',
        Icons.groups_rounded,
        3,
        DesignTokens.primary,
      ),
      (
        'Focus Audio',
        'Choose a calm study atmosphere',
        Icons.graphic_eq_rounded,
        1,
        DesignTokens.success,
      ),
      (
        'App Control',
        'Protect the attention you chose',
        Icons.shield_rounded,
        4,
        DesignTokens.motivation,
      ),
    ];
    return SizedBox(
      height: 184,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, index) {
          final item = items[index];
          return SizedBox(
            width: 206,
            child: MomentumCard(
              padding: const EdgeInsets.all(18),
              onTap: () => onOpen(item.$4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: item.$5.withValues(alpha: .13),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(9),
                      child: Icon(item.$3, color: item.$5),
                    ),
                  ),
                  const Spacer(),
                  Text(item.$1, style: Theme.of(context).textTheme.titleMedium),
                  Text(item.$2, maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DailyChallenge extends StatelessWidget {
  const _DailyChallenge({required this.onStart});
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) => MomentumCard(
    child: Row(
      children: [
        const CircleAvatar(
          radius: 25,
          backgroundColor: Color(0x33FFC93C),
          child: Icon(Icons.emoji_events_rounded, color: DesignTokens.warning),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Daily challenge',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Text('Give one task ten protected minutes.'),
            ],
          ),
        ),
        TextButton(onPressed: onStart, child: const Text('Start')),
      ],
    ),
  );
}

class _FocusInsight extends StatelessWidget {
  const _FocusInsight({required this.onOpenProgress});
  final VoidCallback onOpenProgress;

  @override
  Widget build(BuildContext context) => MomentumCard(
    onTap: onOpenProgress,
    child: Row(
      children: [
        const Icon(Icons.lightbulb_rounded, color: DesignTokens.reward),
        const SizedBox(width: 14),
        const Expanded(
          child: Text(
            'One small action is enough. Your patterns become clearer each time you show up.',
          ),
        ),
        const Icon(Icons.chevron_right_rounded),
      ],
    ),
  );
}

class _HomeScreenState extends State<HomeScreen> {
  String? _mood;

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  Future<void> _quickStart(
    BuildContext context,
    AppDependencies deps, {
    int minutes = 10,
  }) async {
    final ok = await deps.contract.quickStart(
      taskId: deps.home.selectedTask?.id,
      minutes: minutes,
    );
    if (!context.mounted) {
      return;
    }
    if (ok) {
      _open(context, const FocusScreen());
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not start a session. Please try again.'),
        ),
      );
    }
  }

  Future<void> _pickTask(BuildContext context, HomeController home) async {
    final id = await showTaskPicker(
      context,
      tasks: home.openTasks,
      selectedId: home.selectedTask?.id,
    );
    if (id != null) {
      home.selectTask(id.isEmpty ? null : id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final home = deps.home;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([home, deps.focus, deps.progress]),
          builder: (context, _) {
            final active = deps.focus.session;
            final freshStart =
                active == null &&
                RecoveryPolicy.needsFreshStart(
                  deps.progress.daysSinceLastSession,
                );
            return FocusAtmosphere(
              child: ListView(
                padding: const EdgeInsets.all(Spacing.screen),
                children: [
                  Row(
                    children: [
                      const MomentumLogo(size: 32),
                      const SizedBox(width: Spacing.xs),
                      Text(
                        'Momentum',
                        style: text.titleMedium?.copyWith(letterSpacing: 3),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Settings',
                        icon: const Icon(Icons.settings_outlined),
                        onPressed: () => _open(context, const SettingsScreen()),
                      ),
                    ],
                  ),
                  const SizedBox(height: Spacing.md),
                  _Greeting(home: home, mood: _mood),
                  const SizedBox(height: Spacing.md),
                  _MoodCheckIn(
                    selected: _mood,
                    onSelected: (value) => setState(() => _mood = value),
                  ),
                  const SizedBox(height: Spacing.md),
                  _todayCard(context, deps, home, text),
                  const SizedBox(height: Spacing.md),
                  if (active != null)
                    _activeCard(context, active, text)
                  else if (freshStart)
                    _freshStartCard(context, deps, text)
                  else
                    _quickStartCard(context, deps, home, text),
                  const SizedBox(height: Spacing.lg),
                  _upNext(context, deps.tasks, home, text),
                  const SizedBox(height: Spacing.lg),
                  if (widget.onOpenSection != null) ...[
                    Text('Explore Momentum', style: text.titleLarge),
                    const SizedBox(height: Spacing.sm),
                    _ExploreMomentum(onOpen: widget.onOpenSection!),
                    const SizedBox(height: Spacing.lg),
                    _DailyChallenge(onStart: () => _quickStart(context, deps)),
                    const SizedBox(height: Spacing.md),
                    _FocusInsight(
                      onOpenProgress: () => widget.onOpenSection!(2),
                    ),
                  ],
                  const SizedBox(height: 100),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _activeCard(BuildContext context, FocusSession s, TextTheme text) {
    return MomentumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Session in progress', style: text.titleLarge),
          const SizedBox(height: Spacing.xs),
          Text(
            s.state == SessionState.paused
                ? 'Your session is paused. Pick up where you left off.'
                : 'Your session is running.',
          ),
          const SizedBox(height: Spacing.md),
          MomentumButton(
            label: 'Return to session',
            onPressed: () => _open(context, const FocusScreen()),
          ),
        ],
      ),
    );
  }

  Widget _freshStartCard(
    BuildContext context,
    AppDependencies deps,
    TextTheme text,
  ) {
    return MomentumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Welcome back', style: text.titleLarge),
          const SizedBox(height: Spacing.xs),
          const Text(MessageCatalog.freshStart),
          const SizedBox(height: Spacing.md),
          MomentumButton(
            label: 'Start a 10-minute restart',
            onPressed: () => _quickStart(context, deps),
          ),
          OutlinedButton(
            onPressed: () => _quickStart(context, deps, minutes: 25),
            child: const Text('Start 25-minute Pomodoro'),
          ),
          TextButton(
            onPressed: () => _open(context, const RecoveryScreen()),
            child: const Text('Other ways to restart'),
          ),
        ],
      ),
    );
  }

  Widget _quickStartCard(
    BuildContext context,
    AppDependencies deps,
    HomeController home,
    TextTheme text,
  ) {
    final selected = home.selectedTask;
    return MomentumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Start small', style: text.titleLarge),
          const SizedBox(height: Spacing.xs),
          const Text(
            'Ten minutes is enough to begin. You can pause or stop at any time.',
          ),
          const SizedBox(height: Spacing.md),
          if (home.hasOpenTasks)
            Padding(
              padding: const EdgeInsets.only(bottom: Spacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      selected == null
                          ? 'No task selected'
                          : 'Focusing on: ${selected.title}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: () => _pickTask(context, home),
                    child: Text(selected == null ? 'Choose task' : 'Change'),
                  ),
                ],
              ),
            ),
          MomentumButton(
            label: 'Start 10-minute focus',
            onPressed: () => _quickStart(context, deps),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _quickStart(context, deps, minutes: 25),
            icon: const Icon(Icons.timer_rounded),
            label: const Text('Start 25-minute Pomodoro'),
          ),
          TextButton(
            onPressed: () => _open(
              context,
              ContractScreen(initialTaskId: home.selectedTask?.id),
            ),
            child: const Text('Plan a custom session'),
          ),
        ],
      ),
    );
  }

  Widget _todayCard(
    BuildContext context,
    AppDependencies deps,
    HomeController home,
    TextTheme text,
  ) {
    final profile = deps.profile.profile;
    final progress = deps.progress;
    final target = home.dailyTargetMinutes;
    final done = progress.todayFocusMinutes;
    final complete = progress.completedToday;
    final best = progress.bestFocusWindow;
    final plannedWindow = profile.focusWindow;
    return MomentumCard(
      child: Row(
        children: [
          MomentumRing(
            size: 94,
            progress: complete / profile.targetSessions,
            label: 'Daily session target',
            child: FittedBox(
              child: Text(
                '$complete/${profile.targetSessions}',
                style: text.titleMedium,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Today’s Momentum', style: text.titleMedium),
                Text(
                  done == 0
                      ? 'Your first session starts here.'
                      : '$done of $target minutes of focus',
                ),
                if (profile.streaksEnabled && progress.streak > 0)
                  Text('${progress.streak} days of momentum'),
                if (best == null && plannedWindow != 'Any time')
                  Text(
                    'Your preferred focus time: $plannedWindow',
                    style: text.bodySmall,
                  ),
                if (best != null)
                  Text('Best focus window: $best', style: text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _upNext(
    BuildContext context,
    TaskController tasks,
    HomeController home,
    TextTheme text,
  ) {
    final Widget body;
    switch (home.status) {
      case LoadStatus.loading:
        body = const Center(
          child: Padding(
            padding: EdgeInsets.all(Spacing.lg),
            child: CircularProgressIndicator(),
          ),
        );
      case LoadStatus.failed:
        body = MomentumCard(
          child: EmptyState(
            icon: Icons.error_outline,
            title: 'We could not load your tasks',
            message: 'Your data is safe. Please try again.',
            actionLabel: 'Try again',
            onAction: tasks.load,
          ),
        );
      case LoadStatus.ready:
        if (!home.hasOpenTasks) {
          body = MomentumCard(
            child: EmptyState(
              icon: Icons.checklist,
              title: 'No tasks yet',
              message:
                  'Add one concrete thing to study, or just start a focus session.',
              actionLabel: 'Add a task',
              onAction: () => _open(context, const TaskEditorScreen()),
            ),
          );
        } else {
          body = Column(
            children: [
              for (final t in home.upNext)
                Padding(
                  padding: const EdgeInsets.only(bottom: Spacing.xs),
                  child: MomentumCard(
                    padding: const EdgeInsets.all(Spacing.md),
                    onTap: () => home.selectTask(t.id),
                    child: Row(
                      children: [
                        if (tasks.subjectById(t.subjectId) != null) ...[
                          SubjectDot(
                            colorKey: tasks.subjectById(t.subjectId)!.colorKey,
                          ),
                          const SizedBox(width: Spacing.sm),
                        ],
                        Expanded(child: Text(t.title)),
                        if (t.dueAt != null) Text(formatDate(t.dueAt!)),
                        if (t.id == home.selectedTask?.id)
                          const Padding(
                            padding: EdgeInsets.only(left: Spacing.xs),
                            child: Icon(Icons.check_circle, size: 20),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Today’s focus plan', style: text.titleMedium),
            ),
            if (home.hasOpenTasks && widget.onOpenTasks != null)
              TextButton(
                onPressed: widget.onOpenTasks,
                child: const Text('See all'),
              ),
          ],
        ),
        const SizedBox(height: Spacing.xs),
        body,
      ],
    );
  }
}
