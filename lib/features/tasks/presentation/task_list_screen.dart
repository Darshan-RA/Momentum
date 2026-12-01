import 'package:flutter/material.dart';

import '../../../app_dependencies.dart';
import '../../../app_scope.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/time/date_format.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/momentum_card.dart';
import '../../../core/widgets/subject_dot.dart';
import '../application/task_controller.dart';
import '../domain/task.dart';
import 'new_subject_dialog.dart';
import 'task_editor_screen.dart';

class TaskListScreen extends StatelessWidget {
  const TaskListScreen({super.key});

  Future<void> _openEditor(BuildContext context, {Task? task}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TaskEditorScreen(
          task: task,
          initialSubjectId: AppScope.of(context).tasks.filterSubjectId,
        ),
      ),
    );
  }

  Future<void> _newSubject(BuildContext context, TaskController c) async {
    final title = await showNewSubjectDialog(context);
    if (title == null) {
      return;
    }
    final subject = await c.createSubject(title);
    if (!context.mounted) {
      return;
    }
    if (subject == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not add that subject.')),
      );
    } else {
      c.setFilter(subject.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return ListenableBuilder(
      listenable: deps.tasks,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Tasks'),
            actions: [
              IconButton(
                tooltip: 'Add task',
                icon: const Icon(Icons.add),
                onPressed: () => _openEditor(context),
              ),
            ],
          ),
          body: _body(context, deps),
        );
      },
    );
  }

  Widget _body(BuildContext context, AppDependencies deps) {
    final c = deps.tasks;
    switch (c.status) {
      case LoadStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case LoadStatus.failed:
        return Center(
          child: EmptyState(
            icon: Icons.error_outline,
            title: 'We could not load your tasks',
            message: 'Your data is safe. Please try again.',
            actionLabel: 'Try again',
            onAction: c.load,
          ),
        );
      case LoadStatus.ready:
        final tasks = c.visibleTasks;
        return Column(
          children: [
            _filterBar(context, c),
            Expanded(
              child: tasks.isEmpty
                  ? Center(
                      child: SingleChildScrollView(
                        child: EmptyState(
                          icon: Icons.checklist,
                          title: c.filterSubjectId == null
                              ? 'No tasks yet'
                              : 'No tasks in this subject',
                          message:
                              'Add one concrete thing to study. Small is fine.',
                          actionLabel: 'Add a task',
                          onAction: () => _openEditor(context),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        Spacing.screen,
                        Spacing.xs,
                        Spacing.screen,
                        Spacing.lg,
                      ),
                      itemCount: tasks.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: Spacing.xs),
                      itemBuilder: (context, i) =>
                          _taskTile(context, deps, tasks[i]),
                    ),
            ),
          ],
        );
    }
  }

  Widget _chip(Widget chip) => Padding(
    padding: const EdgeInsets.only(right: Spacing.xs),
    child: chip,
  );

  Widget _filterBar(BuildContext context, TaskController c) {
    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: Spacing.screen,
          vertical: Spacing.xs,
        ),
        children: [
          _chip(
            ChoiceChip(
              label: const Text('All'),
              selected: c.filterSubjectId == null,
              onSelected: (_) => c.setFilter(null),
            ),
          ),
          for (final s in c.subjects)
            _chip(
              ChoiceChip(
                avatar: SubjectDot(colorKey: s.colorKey),
                label: Text(s.title),
                selected: c.filterSubjectId == s.id,
                onSelected: (_) => c.setFilter(s.id),
              ),
            ),
          _chip(
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('New subject'),
              onPressed: () => _newSubject(context, c),
            ),
          ),
        ],
      ),
    );
  }

  Widget _taskTile(BuildContext context, AppDependencies deps, Task task) {
    final c = deps.tasks;
    final theme = Theme.of(context);
    final subject = c.subjectById(task.subjectId);
    final now = deps.clock.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final overdue =
        task.isOpen && task.dueAt != null && task.dueAt!.isBefore(startOfToday);
    final done = !task.isOpen;

    return MomentumCard(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.xs,
        vertical: Spacing.xs,
      ),
      onTap: () => _openEditor(context, task: task),
      child: Row(
        children: [
          Semantics(
            label: 'Mark ${task.title} as done',
            child: Checkbox(
              value: done,
              onChanged: (v) => c.setDone(task, v ?? false),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    decoration: done ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (subject != null || task.dueAt != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Wrap(
                      spacing: Spacing.sm,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (subject != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SubjectDot(colorKey: subject.colorKey),
                              const SizedBox(width: 6),
                              Text(subject.title),
                            ],
                          ),
                        if (task.dueAt != null)
                          Text(
                            'Due ${formatDate(task.dueAt!)}',
                            style: overdue
                                ? TextStyle(color: theme.colorScheme.error)
                                : null,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'More',
            onSelected: (_) async {
              final ok = await c.archiveTask(task);
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Could not archive that task.')),
                );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem<String>(value: 'archive', child: Text('Archive')),
            ],
          ),
        ],
      ),
    );
  }
}
