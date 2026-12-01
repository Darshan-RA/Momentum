import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_scope.dart';
import '../../core/time/date_format.dart';
import '../../core/widgets/focus_atmosphere.dart';
import '../../core/widgets/momentum_card.dart';
import '../../core/widgets/subject_dot.dart';
import '../contract/presentation/contract_screen.dart';
import '../focus/focus_screen.dart';
import '../progress/domain/progress_summary.dart';
import '../progress/presentation/progress_screen.dart';
import '../tasks/presentation/task_list_screen.dart';

const studyChannel = MethodChannel('momentum/study');

class StudyScreen extends StatelessWidget {
  const StudyScreen({super.key});

  Future<void> _start(
    BuildContext context,
    int minutes, [
    String? taskId,
  ]) async {
    final deps = AppScope.of(context);
    if (deps.focus.session != null ||
        await deps.contract.quickStart(minutes: minutes, taskId: taskId)) {
      if (!context.mounted) return;
      Navigator.of(
        context,
      ).push<void>(MaterialPageRoute(builder: (_) => const FocusScreen()));
    }
  }

  Future<void> _pickExamDate(BuildContext context) async {
    final deps = AppScope.of(context);
    final today = localDay(deps.clock.now());
    final old = DateTime.tryParse(deps.profile.profile.examDate ?? '');
    final day = await showDatePicker(
      context: context,
      initialDate: old != null && !old.isBefore(today) ? old : today,
      firstDate: today,
      lastDate: DateTime(today.year + 5, 12, 31),
    );
    if (day != null) {
      await deps.profile.update(
        deps.profile.profile.copyWith(examDate: day.toIso8601String()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Study')),
      body: FocusAtmosphere(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            deps.profile,
            deps.tasks,
            deps.progress,
            deps.focus,
          ]),
          builder: (context, _) {
            final tasks = deps.tasks.openTasks;
            final exam = DateTime.tryParse(deps.profile.profile.examDate ?? '');
            final day = localDay(deps.clock.now());
            final remaining = exam == null
                ? null
                : dayIndex(exam) - dayIndex(day);
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                MomentumCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Today’s plan',
                        style: theme.textTheme.headlineSmall,
                      ),
                      if (tasks.isEmpty)
                        const Text(
                          'Give yourself one clear task, or start a session right away.',
                        ),
                      for (final task in tasks.take(3))
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(task.title),
                          leading: Icon(
                            Icons.radio_button_unchecked,
                            size: 17,
                            color: theme.colorScheme.secondary,
                          ),
                          subtitle: task.estimatedSessions == null
                              ? null
                              : Text(
                                  '${task.estimatedSessions} estimated sessions',
                                ),
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ContractScreen(initialTaskId: task.id),
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () =>
                            _start(context, 25, tasks.firstOrNull?.id),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(
                          deps.focus.session != null
                              ? 'Return to focus'
                              : tasks.isEmpty
                              ? 'Start Pomodoro'
                              : 'Start next session',
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: () =>
                                _start(context, 10, tasks.firstOrNull?.id),
                            child: const Text('10 min'),
                          ),
                          TextButton(
                            onPressed: () =>
                                _start(context, 50, tasks.firstOrNull?.id),
                            child: const Text('50 min'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) => const ContractScreen(),
                              ),
                            ),
                            child: const Text('Custom session'),
                          ),
                          TextButton(
                            onPressed: () {
                              deps.tasks.setFilter(null);
                              Navigator.of(context).push<void>(
                                MaterialPageRoute(
                                  builder: (_) => const TaskListScreen(),
                                ),
                              );
                            },
                            child: const Text('All tasks'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                MomentumCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Subjects', style: theme.textTheme.titleMedium),
                      if (deps.tasks.subjects.isEmpty)
                        const Text(
                          'Add your first subject from the task list.',
                        ),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final subject in deps.tasks.subjects)
                            ActionChip(
                              avatar: SubjectDot(colorKey: subject.colorKey),
                              label: Text(subject.title),
                              onPressed: () async {
                                deps.tasks.setFilter(subject.id);
                                await Navigator.of(context).push<void>(
                                  MaterialPageRoute(
                                    builder: (_) => const TaskListScreen(),
                                  ),
                                );
                                deps.tasks.setFilter(null);
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                MomentumCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Exam and revision',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(switch (remaining) {
                        null => 'Set a date to plan your revision.',
                        < 0 => 'The saved exam date has passed.',
                        0 => 'Your exam is today.',
                        _ =>
                          '$remaining days until your exam · ${formatDate(exam!)}',
                      }),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: () => _pickExamDate(context),
                            child: const Text('Set exam date'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) => const TaskListScreen(),
                              ),
                            ),
                            child: const Text('Plan revision tasks'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const MomentumCard(child: StudySounds()),
                const SizedBox(height: 14),
                MomentumCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Session history',
                        style: theme.textTheme.titleMedium,
                      ),
                      if (!deps.progress.hasHistory)
                        const Text(
                          'This is where your recent sessions will appear.',
                        ),
                      for (final session in deps.progress.history.take(8))
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            deps.tasks.taskById(session.taskId)?.title ??
                                'Focus session',
                          ),
                          subtitle: Text(
                            '${formatDate(session.startedAt.toLocal())} · ${session.actualSeconds ~/ 60} min',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => showSessionDetails(context, session),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

const _tracks = <String, String>{
  'Deep Focus': 'Slow ambient chords for long sessions.',
  'Calm Focus': 'Rain and soft tones for a quiet start.',
  'Alpha-inspired': 'Gentle textures for relaxed concentration.',
  'Beta-inspired': 'A light pulse for active study.',
  'Gamma-inspired': 'Brighter textures for revision.',
  'Dopamine Reset': 'Low-stimulation sound for a scrolling break.',
  'Exam Mode': 'A steady instrumental study pulse.',
};

class StudySounds extends StatefulWidget {
  const StudySounds({super.key});

  static final playing = ValueNotifier<String?>(null);
  static final paused = ValueNotifier<bool>(false);
  static final volume = ValueNotifier<double>(.4);

  static Future<void> stop({bool fade = false}) async {
    if (playing.value == null) return;
    await studyChannel.invokeMethod<void>('sound', {
      'track': null,
      'fade': fade,
    });
    playing.value = null;
    paused.value = false;
  }

  @override
  State<StudySounds> createState() => _StudySoundsState();
}

class _StudySoundsState extends State<StudySounds> {
  bool _changing = false;

  Future<void> _audio(Future<void> Function() run) async {
    if (_changing) return;
    setState(() => _changing = true);
    try {
      await run();
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Study audio is unavailable on this device.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

  Future<void> _track(String name) => _audio(() async {
    await studyChannel.invokeMethod<void>('sound', {
      'track': name,
      'volume': StudySounds.volume.value,
    });
    StudySounds.playing.value = name;
    StudySounds.paused.value = false;
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      StudySounds.playing,
      StudySounds.paused,
      StudySounds.volume,
    ]),
    builder: (context, _) {
      final track = StudySounds.playing.value;
      final paused = StudySounds.paused.value;
      final focus = AppScope.of(context).focus;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Focus Audio', style: Theme.of(context).textTheme.titleMedium),
          Text(
            track == null
                ? 'No music'
                : '${paused ? 'Paused' : 'Now playing'} · $track',
          ),
          if (track != null) ...[
            Text(_tracks[track]!),
            if (focus.session != null)
              const Text('Audio fades out when your session ends.'),
            _Waveform(active: !paused),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            children: [
              for (final name in _tracks.keys)
                ChoiceChip(
                  label: Text(name),
                  selected: name == track,
                  onSelected: _changing ? null : (_) => _track(name),
                ),
            ],
          ),
          if (track != null) ...[
            Slider(
              value: StudySounds.volume.value,
              label: '${(StudySounds.volume.value * 100).round()}%',
              semanticFormatterCallback: (value) =>
                  'Volume ${(value * 100).round()} percent',
              onChanged: (value) {
                StudySounds.volume.value = value;
                studyChannel
                    .invokeMethod<void>('volume', {'value': value})
                    .catchError((Object _) {});
              },
            ),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: _changing
                      ? null
                      : () => _audio(() async {
                          await studyChannel.invokeMethod<void>('pauseAudio', {
                            'pause': !paused,
                          });
                          StudySounds.paused.value = !paused;
                        }),
                  child: Text(paused ? 'Resume audio' : 'Pause audio'),
                ),
                TextButton(
                  onPressed: _changing
                      ? null
                      : () => _audio(() => StudySounds.stop()),
                  child: const Text('Stop audio'),
                ),
              ],
            ),
          ],
        ],
      );
    },
  );
}

class _Waveform extends StatelessWidget {
  const _Waveform({required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.secondary;
    return SizedBox(
      height: 34,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var index = 0; index < 24; index++)
            AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 240),
              width: 3,
              height: active ? 6.0 + (index * 17 % 26) : 4,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: .65),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
        ],
      ),
    );
  }
}
