import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../core/widgets/momentum_card.dart';
import '../domain/browser_protection_capability.dart';

class BrowserPreferencesScreen extends StatelessWidget {
  const BrowserPreferencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profileController = AppScope.of(context).profile;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Browser focus')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: profileController,
          builder: (context, _) {
            final p = profileController.profile;
            return ListView(
              padding: const EdgeInsets.all(Spacing.screen),
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Browser-free pledge'),
                  subtitle: const Text(
                    'Remind me to stay out of my browser during focus. This is a promise to myself, not a block.',
                  ),
                  value: p.browserFreePledge,
                  onChanged: (v) => profileController.update(
                    p.copyWith(browserFreePledge: v),
                  ),
                ),
                const SizedBox(height: Spacing.md),
                Text('What Momentum can do', style: text.titleMedium),
                const SizedBox(height: Spacing.xs),
                for (final f in BrowserFeature.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Spacing.xs),
                    child: MomentumCard(
                      padding: const EdgeInsets.all(Spacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            BrowserProtectionReport.title(f),
                            style: text.titleSmall,
                          ),
                          Text(
                            BrowserProtectionReport.label(
                              BrowserProtectionReport.current[f]!,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(BrowserProtectionReport.explanation(f)),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: Spacing.sm),
                const Text(
                  'Momentum never reads, stores or sends your browsing history.',
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
