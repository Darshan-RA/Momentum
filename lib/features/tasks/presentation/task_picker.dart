import 'package:flutter/material.dart';

import '../domain/task.dart';

/// Returns the chosen task id, '' for "no task", or null if dismissed.
Future<String?> showTaskPicker(
  BuildContext context, {
  required List<Task> tasks,
  String? selectedId,
}) {
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: const Text('No task (just focus)'),
            onTap: () => Navigator.of(sheetContext).pop(''),
          ),
          for (final t in tasks)
            ListTile(
              title: Text(t.title),
              selected: t.id == selectedId,
              onTap: () => Navigator.of(sheetContext).pop(t.id),
            ),
        ],
      ),
    ),
  );
}
