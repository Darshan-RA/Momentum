import 'package:flutter/material.dart';

import '../../../core/theme/design_tokens.dart';
import '../domain/session_context.dart';

/// Optional check-in. Returns the chosen feeling, or null if skipped.
Future<FeelingState?> showCheckInSheet(BuildContext context) {
  return showModalBottomSheet<FeelingState>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Spacing.screen,
          0,
          Spacing.screen,
          Spacing.screen,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'How are you feeling?',
              style: Theme.of(sheetContext).textTheme.titleLarge,
            ),
            const SizedBox(height: Spacing.xs),
            const Text(
              'Optional. This only shapes a suggestion and is never saved.',
            ),
            const SizedBox(height: Spacing.md),
            Wrap(
              spacing: Spacing.xs,
              runSpacing: Spacing.xs,
              children: [
                for (final f in FeelingState.values)
                  ActionChip(
                    label: Text(f.label),
                    onPressed: () => Navigator.of(sheetContext).pop(f),
                  ),
              ],
            ),
            const SizedBox(height: Spacing.sm),
            TextButton(
              onPressed: () => Navigator.of(sheetContext).pop(),
              child: const Text('Skip'),
            ),
          ],
        ),
      ),
    ),
  );
}
