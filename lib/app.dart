import 'package:flutter/material.dart';

import 'app_dependencies.dart';
import 'app_scope.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_shell.dart';
import 'features/onboarding/domain/profile.dart';
import 'features/onboarding/presentation/welcome_screen.dart';

class MomentumApp extends StatelessWidget {
  const MomentumApp({super.key, required this.deps});

  final AppDependencies deps;

  ThemeMode _mode(ThemeChoice choice) {
    return switch (choice) {
      ThemeChoice.system => ThemeMode.system,
      ThemeChoice.dark => ThemeMode.dark,
      _ => ThemeMode.light,
    };
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      deps: deps,
      child: ListenableBuilder(
        listenable: deps.profile,
        builder: (context, _) {
          final profile = deps.profile.profile;
          return MaterialApp(
            title: 'Momentum',
            debugShowCheckedModeBanner: false,
            theme: switch (profile.themeChoice) {
              ThemeChoice.energyPlayground => AppTheme.energyPlayground,
              ThemeChoice.universe => AppTheme.universe,
              ThemeChoice.deepSpace => AppTheme.cosmic(0xffac95ff, 0xff090817),
              ThemeChoice.aurora => AppTheme.cosmic(0xff5eead4, 0xff081b21),
              ThemeChoice.minimalInk => AppTheme.palette(
                0xff3f4650,
                0xfff6f6f5,
              ),
              ThemeChoice.sunrise => AppTheme.palette(0xff984728, 0xfffff4ec),
              ThemeChoice.highContrast => AppTheme.cosmic(
                0xffffd65e,
                0xff000000,
              ),
              ThemeChoice.lavender => AppTheme.palette(0xff6542a8, 0xfff7f2ff),
              ThemeChoice.ocean => AppTheme.palette(0xff006779, 0xffedf9fc),
              ThemeChoice.sunset => AppTheme.palette(0xff984728, 0xfffff4ec),
              _ => AppTheme.light,
            },
            darkTheme: AppTheme.dark,
            themeMode: _mode(profile.themeChoice),
            builder: (context, child) {
              final media = MediaQuery.of(context);
              return MediaQuery(
                data: media.copyWith(
                  disableAnimations:
                      media.disableAnimations || profile.reduceMotion,
                ),
                child: child!,
              );
            },
            // First run -> onboarding; returning user -> Home.
            home: profile.onboardingComplete
                ? const AppShell()
                : const WelcomeScreen(),
          );
        },
      ),
    );
  }
}
