import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app_scope.dart';
import '../../../core/time/date_format.dart';
import '../../../core/widgets/momentum_card.dart';
import '../../focus/domain/focus_session.dart';
import '../../study/study_screen.dart';
import '../domain/progress_summary.dart';
import 'progress_screen.dart';

const _windows = [7, 30, 365];
const _nodeColors = [
  Color(0xff7c5cff),
  Color(0xff38bdf8),
  Color(0xff3ddc97),
  Color(0xffffb74d),
];

class DopamineMap extends StatefulWidget {
  const DopamineMap({super.key});

  @override
  State<DopamineMap> createState() => _DopamineMapState();
}

class _DopamineMapState extends State<DopamineMap> {
  final _reflection = TextEditingController();
  late final Future<Map<String, dynamic>?> _limits;
  SharedPreferences? _preferences;
  int _window = 0;
  int _offset = 0;

  @override
  void initState() {
    super.initState();
    _limits = loadDistractionStats();
    SharedPreferences.getInstance()
        .then((preferences) {
          if (!mounted) return;
          _reflection.text = preferences.getString('study_brainstorm') ?? '';
          setState(() => _preferences = preferences);
        })
        .catchError((Object _) {});
  }

  @override
  void dispose() {
    _reflection.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final saved = await _preferences?.setString(
      'study_brainstorm',
      _reflection.text.trim(),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved == true
                ? 'Reflection saved on this device.'
                : 'Could not save your reflection.',
          ),
        ),
      );
    }
  }

  void _message(String title, String body) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  void _sessions(String title, List<FocusSession> sessions) {
    final deps = AppScope.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (dialogContext) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          shrinkWrap: true,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            if (sessions.isEmpty)
              const ListTile(
                title: Text('A session will appear here when you study.'),
              ),
            for (final session in sessions)
              ListTile(
                title: Text(
                  deps.tasks.taskById(session.taskId)?.title ?? 'Focus session',
                ),
                subtitle: Text(
                  '${formatDate(session.startedAt.toLocal())} · ${session.actualSeconds ~/ 60} min',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(dialogContext);
                  showSessionDetails(context, session);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _share(String summary) async {
    try {
      await studyChannel.invokeMethod<void>('share', {'text': summary});
    } on Exception {
      await Clipboard.setData(ClipboardData(text: summary));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Snapshot copied. Share it wherever you choose.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);
    final now = localDay(deps.clock.now());
    final days = _windows[_window];
    final last = DateTime(now.year, now.month, now.day - _offset * days);
    final first = DateTime(last.year, last.month, last.day - (days - 1));
    final history = deps.progress.history.reversed.toList();
    int dayOf(FocusSession session) =>
        dayIndex(localDay(session.endedAt ?? session.startedAt));
    final sessions = history
        .where((s) => dayOf(s) >= dayIndex(first) && dayOf(s) <= dayIndex(last))
        .toList();
    final completed = sessions
        .where((s) => s.state == SessionState.completed)
        .toList();
    final minutes =
        sessions.fold<int>(0, (sum, s) => sum + s.actualSeconds) ~/ 60;
    final active = sessions
        .where((s) => s.actualSeconds > 0)
        .map(dayOf)
        .toSet()
        .length;
    final recovered = <FocusSession>[];
    int? lastActive;
    for (final session in history.where((s) => s.actualSeconds > 0)) {
      final day = dayOf(session);
      if (lastActive != null &&
          day - lastActive > 1 &&
          sessions.contains(session)) {
        recovered.add(session);
      }
      lastActive = day;
    }
    final body =
        'My Momentum · ${formatDate(first)}–${formatDate(last)}\n'
        '$minutes minutes focused · ${completed.length} sessions completed · $active active days';
    final best = deps.progress.bestFocusWindow;
    final colors = [
      for (final session in completed.take(36))
        _nodeColors[math.max(
              0,
              deps.tasks.subjects.indexWhere(
                (subject) =>
                    subject.id ==
                    deps.tasks.taskById(session.taskId)?.subjectId,
              ),
            ) %
            _nodeColors.length],
    ];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Dopamine Map', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        const Text(
          'A motivational map of your attention and momentum—not a medical dopamine measurement.',
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          children: [
            for (final (index, label) in [
              (0, 'Week'),
              (1, 'Month'),
              (2, 'Year'),
            ])
              ChoiceChip(
                label: Text(label),
                selected: _window == index,
                onSelected: (_) => setState(() {
                  _window = index;
                  _offset = 0;
                }),
              ),
          ],
        ),
        Row(
          children: [
            IconButton(
              tooltip: 'Previous period',
              onPressed: () => setState(() => _offset++),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                '${formatDate(first)} – ${formatDate(last)}',
                textAlign: TextAlign.center,
              ),
            ),
            IconButton(
              tooltip: 'Next period',
              onPressed: _offset == 0 ? null : () => setState(() => _offset--),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        _Constellation(
          key: ValueKey((first, completed.length)),
          colors: colors,
          minutes: minutes,
          sparks: deps.profile.profile.rewardsEnabled
              ? deps.progress.milestones.length
              : 0,
          recovery: recovered.isNotEmpty,
          openOrb: () => _message(
            'Focus Energy',
            '$minutes minutes of focus recorded in this period.',
          ),
          openSession: (i) => showSessionDetails(context, completed[i]),
          openRecovery: () => _sessions('Recovery Path', recovered),
        ),
        const SizedBox(height: 12),
        Text(
          active == 0
              ? 'Start with one 10-minute session. Your first star will appear here.'
              : recovered.isNotEmpty
              ? 'You returned after a break. That effort is part of your progress.'
              : 'You showed up on $active days. Try keeping one focus window you enjoyed.',
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 14),
        MomentumCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$minutes min focused',
                style: theme.textTheme.headlineSmall,
              ),
              Text('Momentum Flow · $active of $days days'),
              Text('Recovery Path · ${recovered.length} returns after a gap'),
              if (best != null) Text('Focus Zone · $best'),
              TextButton(
                onPressed: () => _sessions(
                  'Sessions in this period',
                  sessions.reversed.toList(),
                ),
                child: const Text('View sessions'),
              ),
              FutureBuilder(
                future: _limits,
                builder: (context, snapshot) {
                  final data = snapshot.data;
                  return TextButton(
                    onPressed: () => _message(
                      'Distraction Gravity',
                      data?['top'] is String
                          ? 'Most used selected app today: ${data!['top']}. ${data['blocks']} redirects today.'
                          : 'Choose apps in Control and allow Usage Access to see your most used selected app.',
                    ),
                    child: const Text('Distraction Gravity'),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('What helped you focus?', style: theme.textTheme.titleMedium),
        const Text(
          'Keep a private note about what worked and what you want to try next.',
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _reflection,
          enabled: _preferences != null,
          minLines: 3,
          maxLines: 5,
          maxLength: 600,
          decoration: const InputDecoration(
            hintText: 'I got started more easily when…',
          ),
        ),
        Wrap(
          spacing: 10,
          children: [
            FilledButton(
              onPressed: _preferences == null ? null : _save,
              child: const Text('Save reflection'),
            ),
            OutlinedButton(
              onPressed: () => _share(body),
              child: const Text('Share snapshot'),
            ),
          ],
        ),
      ],
    );
  }
}

class _Constellation extends StatelessWidget {
  const _Constellation({
    super.key,
    required this.colors,
    required this.minutes,
    required this.sparks,
    required this.recovery,
    required this.openOrb,
    required this.openSession,
    required this.openRecovery,
  });

  final List<Color> colors;
  final int minutes;
  final int sparks;
  final bool recovery;
  final VoidCallback openOrb;
  final ValueChanged<int> openSession;
  final VoidCallback openRecovery;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: SizedBox(
      height: 300,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, 300);
          final points = [
            for (var i = 0; i < colors.length; i++)
              size.center(Offset.zero) +
                  Offset(
                    math.cos(i * 2.39996) *
                        size.width *
                        (.22 + .014 * (i % 12)),
                    math.sin(i * 2.39996) * 300 * (.20 + .016 * (i % 12)),
                  ),
          ];
          final orb = 38.0 + math.min(18, math.sqrt(minutes.toDouble()));
          return InteractiveViewer(
            maxScale: 4,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 660),
              builder: (_, entrance, _) => Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _Stars(
                        points,
                        colors,
                        entrance,
                        sparks,
                        recovery,
                      ),
                    ),
                  ),
                  Center(
                    child: SizedBox.square(
                      dimension: orb + 22,
                      child: IconButton(
                        tooltip: '$minutes minutes of focus',
                        onPressed: openOrb,
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xff7c5cff),
                          foregroundColor: Colors.white,
                        ),
                        icon: Icon(Icons.brightness_5_rounded, size: orb * .60),
                      ),
                    ),
                  ),
                  for (var i = 0; i < points.length; i++)
                    Positioned(
                      left: points[i].dx - 18,
                      top: points[i].dy - 18,
                      child: SizedBox.square(
                        dimension: 36,
                        child: IconButton(
                          onPressed: () => openSession(i),
                          tooltip: 'Focus session ${i + 1}',
                          padding: EdgeInsets.zero,
                          icon: Icon(
                            Icons.circle,
                            size: 11 * entrance,
                            color: colors[i],
                          ),
                        ),
                      ),
                    ),
                  if (recovery)
                    Positioned(
                      left: 4,
                      bottom: 3,
                      child: IconButton(
                        tooltip: 'Recovery Path',
                        onPressed: openRecovery,
                        icon: const Icon(
                          Icons.alt_route,
                          color: Color(0xff3ddc97),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _Stars extends CustomPainter {
  const _Stars(
    this.points,
    this.colors,
    this.entrance,
    this.sparks,
    this.recovery,
  );
  final List<Offset> points;
  final List<Color> colors;
  final double entrance;
  final int sparks;
  final bool recovery;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment.topLeft,
          radius: 1.35,
          colors: [
            Color(0xfffff3fb),
            Color(0xffeee9ff),
            Color(0xffe7f3ff),
            Color(0xfffff8dc),
          ],
        ).createShader(rect),
    );
    final random = math.Random(52);
    for (var i = 0; i < 53 + sparks * 2; i++) {
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
        i < 53 ? .8 : 1.5,
        Paint()
          ..color = i < 53 ? const Color(0x707c5cff) : const Color(0xffffb74d),
      );
    }
    var previous = size.center(Offset.zero);
    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      canvas.drawLine(
        previous,
        Offset.lerp(previous, point, entrance)!,
        Paint()
          ..color = colors[i].withValues(alpha: recovery ? .50 : .31)
          ..strokeWidth = 1.25,
      );
      canvas.drawCircle(
        point,
        6 + entrance * 3,
        Paint()
          ..color = colors[i].withValues(alpha: entrance * .55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
      previous = point;
    }
  }

  @override
  bool shouldRepaint(_Stars oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.colors != colors ||
      oldDelegate.entrance != entrance ||
      oldDelegate.sparks != sparks ||
      oldDelegate.recovery != recovery;
}
