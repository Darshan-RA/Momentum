import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/momentum_button.dart';
import '../../../core/widgets/momentum_card.dart';
import '../../focus/focus_screen.dart';
import '../../protection/presentation/protection_settings_screen.dart';
import '../../psychology/data/message_catalog.dart';
import '../../psychology/domain/recommendation_engine.dart';
import '../../psychology/domain/session_context.dart';
import '../../psychology/presentation/check_in_sheet.dart';
import '../../tasks/presentation/task_picker.dart';
import '../application/contract_controller.dart';

/// Single-screen contract: task, intention, duration, optional if-then plan.
class ContractScreen extends StatefulWidget {
  const ContractScreen({super.key, this.initialTaskId});

  final String? initialTaskId;

  @override
  State<ContractScreen> createState() => _ContractScreenState();
}

class _ContractScreenState extends State<ContractScreen> {
  late final TextEditingController _intention;
  late final TextEditingController _plan;
  bool _ready = false;
  bool _starting = false;
  Recommendation? _suggestion;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) {
      return;
    }
    _ready = true;
    final c = AppScope.of(context).contract;
    if (widget.initialTaskId != null && c.taskId == null) {
      c.taskId = widget.initialTaskId;
    }
    // The draft lives in the controller, so it survives going back.
    _intention = TextEditingController(text: c.intention);
    _plan = TextEditingController(text: c.plan);
  }

  @override
  void dispose() {
    _intention.dispose();
    _plan.dispose();
    super.dispose();
  }

  Future<void> _checkIn() async {
    final deps = AppScope.of(context);
    final feeling = await showCheckInSheet(context);
    if (feeling == null || !mounted) {
      return;
    }
    setState(
      () => _suggestion = RecommendationEngine.recommend(
        SessionContext(
          feeling: feeling,
          recentEarlyEnds: deps.progress.recentEarlyEnds,
        ),
      ),
    );
  }

  Future<void> _customMinutes(ContractController c) async {
    final field = TextEditingController(text: '${c.minutes}');
    final value = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Custom length'),
        content: TextField(
          controller: field,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Minutes (1 to 180)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(
              dialogContext,
            ).pop(int.tryParse(field.text.trim())),
            child: const Text('Use'),
          ),
        ],
      ),
    );
    field.dispose();
    if (value != null && mounted) {
      c.setMinutes(value.clamp(1, 180).toInt());
    }
  }

  Future<void> _pickTask() async {
    final deps = AppScope.of(context);
    final id = await showTaskPicker(
      context,
      tasks: deps.home.openTasks,
      selectedId: deps.contract.taskId,
    );
    if (id != null) {
      deps.contract.setTask(id.isEmpty ? null : id);
    }
  }

  Future<void> _start() async {
    final deps = AppScope.of(context);
    setState(() => _starting = true);
    final error = await deps.contract.start();
    if (!mounted) {
      return;
    }
    if (error != null) {
      setState(() => _starting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const FocusScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final c = deps.contract;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Focus contract')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            c,
            deps.tasks,
            deps.profile,
            deps.protection,
          ]),
          builder: (context, _) {
            final task = deps.tasks.taskById(c.taskId);
            final custom = !ContractController.durationOptions.contains(
              c.minutes,
            );
            return ListView(
              padding: const EdgeInsets.all(Spacing.screen),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        task == null
                            ? 'No task selected'
                            : 'Task: ${task.title}',
                        style: text.titleMedium,
                      ),
                    ),
                    TextButton(
                      onPressed: _pickTask,
                      child: Text(task == null ? 'Choose' : 'Change'),
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.sm),
                TextField(
                  controller: _intention,
                  onChanged: c.setIntention,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'What will you complete? (optional)',
                  ),
                ),
                const SizedBox(height: Spacing.lg),
                Text('Duration', style: text.titleSmall),
                const SizedBox(height: Spacing.xs),
                Wrap(
                  spacing: Spacing.xs,
                  runSpacing: Spacing.xs,
                  children: [
                    for (final m in ContractController.durationOptions)
                      ChoiceChip(
                        label: Text('$m min'),
                        selected: c.minutes == m,
                        onSelected: (_) => c.setMinutes(m),
                      ),
                    ChoiceChip(
                      label: Text(custom ? '${c.minutes} min' : 'Custom'),
                      selected: custom,
                      onSelected: (_) => _customMinutes(c),
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.sm),
                TextButton.icon(
                  onPressed: _checkIn,
                  icon: const Icon(Icons.favorite_border),
                  label: const Text('How are you feeling? (optional)'),
                ),
                if (_suggestion != null) _suggestionCard(c, _suggestion!),
                const SizedBox(height: Spacing.md),
                TextField(
                  controller: _plan,
                  onChanged: c.setPlan,
                  decoration: const InputDecoration(
                    labelText: 'If-then plan (optional)',
                    hintText:
                        'If I feel the urge to scroll, I will take three breaths and return.',
                  ),
                  maxLines: 2,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Remember my intention in my history'),
                  subtitle: const Text(
                    'Off by default. Stored on this device only.',
                  ),
                  value: c.saveIntention,
                  onChanged: c.setSaveIntention,
                ),
                MomentumCard(
                  padding: const EdgeInsets.all(Spacing.md),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ProtectionSettingsScreen(),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.shield_outlined),
                      const SizedBox(width: Spacing.sm),
                      Expanded(
                        child: Text(
                          c.protectionMode == 'shield_requested'
                              ? 'Protection: app shielding requested'
                              : 'Protection: gentle reminders',
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
                const SizedBox(height: Spacing.lg),
                MomentumButton(
                  label: 'Start session',
                  busy: _starting,
                  onPressed: _start,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _suggestionCard(ContractController c, Recommendation r) {
    return MomentumCard(
      padding: const EdgeInsets.all(Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(MessageCatalog.forRecommendation(r.kind)),
          const SizedBox(height: Spacing.sm),
          Wrap(
            spacing: Spacing.xs,
            runSpacing: Spacing.xs,
            children: [
              ActionChip(
                label: Text('Use ${r.minutes} min'),
                onPressed: () => c.applyRecommendation(r),
              ),
              if (r.alternateMinutes != null)
                ActionChip(
                  label: Text('Go longer: ${r.alternateMinutes} min'),
                  onPressed: () => c.applyRecommendation(r, useAlternate: true),
                ),
              ActionChip(
                label: const Text('Keep my choice'),
                onPressed: () => setState(() => _suggestion = null),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
