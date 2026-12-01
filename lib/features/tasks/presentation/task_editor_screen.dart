import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/time/date_format.dart';
import '../../../core/widgets/momentum_button.dart';
import '../application/task_controller.dart';
import '../domain/task.dart';

class TaskEditorScreen extends StatefulWidget {
  const TaskEditorScreen({super.key, this.task, this.initialSubjectId});

  /// Null when creating a new task.
  final Task? task;
  final String? initialSubjectId;

  @override
  State<TaskEditorScreen> createState() => _TaskEditorScreenState();
}

class _TaskEditorScreenState extends State<TaskEditorScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  String? _subjectId;
  DateTime? _due;
  int _estimate = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.task?.title ?? '');
    _subjectId = widget.task?.subjectId ?? widget.initialSubjectId;
    _due = widget.task?.dueAt;
    _estimate = (widget.task?.estimatedSessions ?? 0).clamp(0, 12);
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = AppScope.of(context).clock.now();
    var first = DateTime(now.year - 1, now.month, now.day);
    if (_due != null && _due!.isBefore(first)) {
      first = _due!;
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: _due ?? DateTime(now.year, now.month, now.day),
      firstDate: first,
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (picked != null) {
      setState(() => _due = DateTime(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final deps = AppScope.of(context);
    final existing = widget.task;
    final task = existing == null
        ? Task.create(
            title: _title.text,
            now: deps.clock.now(),
            subjectId: _subjectId,
            dueAt: _due,
            estimatedSessions: _estimate == 0 ? null : _estimate,
          )
        : existing.copyWith(
            title: _title.text.trim(),
            subjectId: _subjectId,
            clearSubject: _subjectId == null,
            dueAt: _due,
            estimatedSessions: _estimate == 0 ? null : _estimate,
            clearDue: _due == null,
            clearEstimate: _estimate == 0,
          );
    setState(() => _saving = true);
    final ok = await deps.tasks.saveTask(task);
    if (!mounted) {
      return;
    }
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
      _showError('Could not save. Please try again.');
    }
  }

  Future<void> _archive() async {
    final deps = AppScope.of(context);
    setState(() => _saving = true);
    final ok = await deps.tasks.archiveTask(widget.task!);
    if (!mounted) {
      return;
    }
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
      _showError('Could not archive that task.');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).tasks;
    final text = Theme.of(context).textTheme;
    final editing = widget.task != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Edit task' : 'New task')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(Spacing.screen),
            children: [
              TextFormField(
                controller: _title,
                autofocus: !editing,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'What will you work on?',
                ),
                validator: TaskController.validateTitle,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _estimate,
                decoration: const InputDecoration(
                  labelText: 'Estimated focus sessions',
                ),
                items: [
                  for (final count in [
                    0,
                    ...List<int>.generate(12, (i) => i + 1),
                  ])
                    DropdownMenuItem(
                      value: count,
                      child: Text(count == 0 ? 'No estimate' : '$count'),
                    ),
                ],
                onChanged: (count) => setState(() => _estimate = count ?? 0),
              ),
              const SizedBox(height: Spacing.lg),
              Text('Subject', style: text.titleSmall),
              const SizedBox(height: Spacing.xs),
              Wrap(
                spacing: Spacing.xs,
                runSpacing: Spacing.xs,
                children: [
                  ChoiceChip(
                    label: const Text('No subject'),
                    selected: _subjectId == null,
                    onSelected: (_) => setState(() => _subjectId = null),
                  ),
                  for (final s in controller.subjects)
                    ChoiceChip(
                      label: Text(s.title),
                      selected: _subjectId == s.id,
                      onSelected: (_) => setState(() => _subjectId = s.id),
                    ),
                ],
              ),
              const SizedBox(height: Spacing.lg),
              Text('Due date (optional)', style: text.titleSmall),
              const SizedBox(height: Spacing.xs),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.event),
                    label: Text(
                      _due == null ? 'Set due date' : formatDate(_due!),
                    ),
                  ),
                  if (_due != null)
                    IconButton(
                      tooltip: 'Clear due date',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => _due = null),
                    ),
                ],
              ),
              const SizedBox(height: Spacing.lg + Spacing.xs),
              MomentumButton(label: 'Save', busy: _saving, onPressed: _save),
              if (editing) ...[
                const SizedBox(height: Spacing.sm),
                MomentumButton(
                  label: 'Archive task',
                  style: MomentumButtonStyle.secondary,
                  onPressed: _saving ? null : _archive,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
