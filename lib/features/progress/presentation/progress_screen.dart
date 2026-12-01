import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/time/date_format.dart';
import '../../../core/widgets/focus_atmosphere.dart';
import '../../../core/widgets/momentum_card.dart';
import '../../focus/domain/focus_session.dart';
import '../../study/study_screen.dart';
import '../domain/progress_summary.dart';
import '../domain/reward_policy.dart';
import 'dopamine_map.dart';

const weekLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final progress = deps.progress;
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Progress'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Today'),
              Tab(text: 'Weekly Momentum'),
              Tab(text: 'Focus Insights'),
              Tab(text: 'Dopamine Map'),
              Tab(text: 'Achievements'),
            ],
          ),
        ),
        body: FocusAtmosphere(
          child: ListenableBuilder(
            listenable: Listenable.merge([progress, deps.profile, deps.tasks]),
            builder: (context, _) {
              final profile = deps.profile.profile;
              final week = progress.summary;
              final completed = progress.completedToday;
              final best = progress.bestFocusWindow;
              final peak = week.days.reduce(
                (a, b) => a.focusSeconds >= b.focusSeconds ? a : b,
              );
              final today = localDay(deps.clock.now());
              final tomorrow = DateTime(today.year, today.month, today.day + 1);
              final tasksToday = deps.tasks.completedBetween(today, tomorrow);
              final tasksWeek = deps.tasks.completedBetween(
                week.days.first.day,
                tomorrow,
              );
              final previous = progress.previousWeek.totalFocusMinutes;
              final comparison = previous > 0
                  ? ((week.totalFocusMinutes - previous) * 100 / previous)
                        .round()
                  : null;
              final subjects = <String, int>{};
              for (final session in progress.history) {
                if (dayIndex(localDay(session.endedAt ?? session.startedAt)) <
                    dayIndex(week.days.first.day)) {
                  continue;
                }
                final task = deps.tasks.taskById(session.taskId);
                final subject =
                    deps.tasks.subjectById(task?.subjectId)?.title ??
                    'Unassigned';
                subjects.update(
                  subject,
                  (value) => value + session.actualSeconds,
                  ifAbsent: () => session.actualSeconds,
                );
              }
              return TabBarView(
                children: [
                  _panel([
                    MomentumCard(
                      child: Row(
                        children: [
                          MomentumRing(
                            size: 105,
                            progress: completed / profile.targetSessions,
                            label: 'Daily focus sessions',
                            child: FittedBox(
                              child: Text(
                                '$completed/${profile.targetSessions}',
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Today’s Momentum',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                Text(
                                  '${progress.todayFocusMinutes} min focused',
                                ),
                                Text('$tasksToday tasks completed'),
                                if (best != null)
                                  Text('Best focus window: $best'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!progress.hasHistory)
                      const MomentumCard(
                        child: Text(
                          'No sessions yet. One short session is enough to begin.',
                        ),
                      ),
                    _block(context, 'Weekly recap', [
                      '${week.totalCompleted} completed session${week.totalCompleted == 1 ? '' : 's'} and ${week.totalFocusMinutes} focus minutes in the last 7 days.',
                    ]),
                    const _DistractionInsights(),
                  ]),
                  _panel([
                    _block(context, 'Weekly Momentum', [
                      '${week.totalFocusMinutes} minutes focused in the last 7 days',
                      if (peak.focusSeconds > 0)
                        'Strongest day: ${weekLabels[peak.day.weekday - 1]}',
                      if (profile.compareWeeks && comparison != null)
                        '${comparison >= 0 ? '+' : ''}$comparison% focus time compared with the previous 7 days',
                      if (profile.compareWeeks && comparison == null)
                        'A previous week of focus time will make a comparison available.',
                    ]),
                    _block(
                      context,
                      'Daily focus minutes',
                      [],
                      chart: _WeekChart(week.days),
                    ),
                    _block(
                      context,
                      'Completed sessions',
                      [],
                      chart: _WeekChart(week.days, line: true),
                    ),
                    _block(context, 'Subject distribution', [
                      if (subjects.isEmpty)
                        'Studied subjects will appear after your sessions.',
                      for (final entry in subjects.entries)
                        '${entry.key}: ${entry.value ~/ 60} min',
                    ]),
                    _block(
                      context,
                      'Study calendar',
                      [],
                      chart: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final day in progress.month.days)
                            Tooltip(
                              message:
                                  '${formatDate(day.day)}: ${day.focusMinutes} min',
                              child: Chip(
                                label: Text('${day.day.day}'),
                                backgroundColor: day.focusSeconds > 0
                                    ? Theme.of(
                                        context,
                                      ).colorScheme.primaryContainer
                                    : null,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ]),
                  _panel([
                    _block(context, 'Focus Insights', [
                      if (best != null) 'Best focus window: $best',
                      'Average session: ${progress.averageMinutes} min',
                      'Tasks completed this week: $tasksWeek',
                      'Completion rate: ${progress.completionPercent}%',
                      'Active days this week: ${week.days.where((day) => day.focusSeconds > 0).length} of 7',
                    ]),
                    const _DistractionInsights(),
                    _block(context, 'A useful next step', [
                      if (best != null)
                        'Try planning your next session for $best.'
                      else
                        'Start a short session to discover what time works for you.',
                    ]),
                  ]),
                  const DopamineMap(),
                  _panel([
                    _block(context, 'Achievements', [
                      if (profile.rewardsEnabled)
                        '${progress.points} Momentum points',
                      if (profile.streaksEnabled)
                        '${progress.streak} day study streak',
                      if (!profile.rewardsEnabled)
                        'Points and milestones are off in Settings.',
                      if (profile.rewardsEnabled && progress.milestones.isEmpty)
                        'Showing up is a milestone in itself. Your earned milestones will appear here.',
                    ]),
                    if (profile.rewardsEnabled)
                      for (final milestone in progress.milestones)
                        MomentumCard(
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.emoji_events_outlined),
                            title: Text(milestone.title),
                            subtitle: Text(milestone.description),
                          ),
                        ),
                  ]),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

Widget _panel(List<Widget> cards) => ListView.separated(
  padding: const EdgeInsets.all(20),
  itemCount: cards.length,
  itemBuilder: (_, i) => cards[i],
  separatorBuilder: (_, _) => const SizedBox(height: 14),
);

Widget _block(
  BuildContext context,
  String title,
  List<String> lines, {
  Widget? chart,
}) => MomentumCard(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      for (final line in lines)
        Padding(padding: const EdgeInsets.only(top: 6), child: Text(line)),
      if (chart != null)
        Padding(padding: const EdgeInsets.only(top: 14), child: chart),
    ],
  ),
);

class _DistractionInsights extends StatelessWidget {
  const _DistractionInsights();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: loadDistractionStats(),
    builder: (context, snapshot) {
      final data = snapshot.data;
      return _block(context, 'Distraction Control', [
        if (data == null)
          'App-limit activity is available when Android protection is in use.'
        else ...[
          '${data['blocks'] ?? 0} redirects today',
          if (data['top'] is String) 'Most used selected app: ${data['top']}',
        ],
      ]);
    },
  );
}

Future<Map<String, dynamic>?> loadDistractionStats() async {
  try {
    return await studyChannel.invokeMapMethod<String, dynamic>('limitStats');
  } catch (_) {
    return null;
  }
}

class _WeekChart extends StatelessWidget {
  const _WeekChart(this.days, {this.line = false});
  final List<DaySummary> days;
  final bool line;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final values = days
        .map((day) => line ? day.completedCount : day.focusMinutes)
        .toList();
    final max = values.fold<int>(1, (a, b) => a > b ? a : b);
    return Column(
      children: [
        Semantics(
          label: days
              .asMap()
              .entries
              .map(
                (entry) =>
                    '${weekLabels[entry.value.day.weekday - 1]}: ${values[entry.key]}',
              )
              .join(', '),
          child: TweenAnimationBuilder<double>(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 750),
            tween: Tween(begin: 0, end: 1),
            builder: (_, progress, _) => SizedBox(
              width: double.infinity,
              height: 118,
              child: CustomPaint(
                painter: _Trace(
                  values.map((v) => v / max * progress).toList(),
                  line ? colors.tertiary : colors.secondary,
                  line,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < days.length; i++)
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${values[i]}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    Text(
                      weekLabels[days[i].day.weekday - 1],
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Trace extends CustomPainter {
  const _Trace(this.values, this.color, this.line);
  final List<double> values;
  final Color color;
  final bool line;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / values.length;
    final points = [
      for (var i = 0; i < values.length; i++)
        Offset(
          unit * (i + .5),
          size.height - 4 - values[i] * (size.height - 10),
        ),
    ];
    if (line) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      for (final point in points) {
        canvas.drawCircle(point, 4, Paint()..color = color);
      }
    } else {
      for (final point in points) {
        canvas.drawRRect(
          RRect.fromLTRBR(
            point.dx - unit * .25,
            point.dy,
            point.dx + unit * .25,
            size.height,
            const Radius.circular(5),
          ),
          Paint()..color = color,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Trace oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.line != line ||
      oldDelegate.color != color;
}

Future<void> showSessionDetails(
  BuildContext context,
  FocusSession session,
) async {
  final deps = AppScope.of(context);
  final task = deps.tasks.taskById(session.taskId);
  final subject = deps.tasks.subjectById(task?.subjectId);
  final reflection = await deps.progress.reflectionFor(session.id);
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              task?.title ?? 'Focus session',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            if (subject != null) Text(subject.title),
            Text(
              '${formatDate(session.startedAt.toLocal())} · ${session.actualSeconds ~/ 60} min',
            ),
            if (session.intention?.isNotEmpty == true) Text(session.intention!),
            if (reflection?.feedback?.isNotEmpty == true)
              Text(reflection!.feedback!),
            if (reflection?.note?.isNotEmpty == true) Text(reflection!.note!),
          ],
        ),
      ),
    ),
  );
}
