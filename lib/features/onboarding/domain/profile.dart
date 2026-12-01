enum StudyGoal { exam, assignments, habit, competitive }

extension StudyGoalLabel on StudyGoal {
  String get label {
    switch (this) {
      case StudyGoal.exam:
        return 'Exam preparation';
      case StudyGoal.assignments:
        return 'Assignments';
      case StudyGoal.habit:
        return 'Daily study habit';
      case StudyGoal.competitive:
        return 'Competitive exam';
    }
  }
}

enum ThemeChoice {
  energyPlayground,
  universe,
  deepSpace,
  aurora,
  minimalInk,
  sunrise,
  highContrast,
  system,
  light,
  dark,
  lavender,
  ocean,
  sunset,
}

extension ThemeChoiceLabel on ThemeChoice {
  String get label => switch (this) {
    ThemeChoice.energyPlayground => 'Energy Playground',
    ThemeChoice.universe => 'Focus Universe',
    ThemeChoice.deepSpace => 'Deep Space',
    ThemeChoice.aurora => 'Aurora',
    ThemeChoice.minimalInk => 'Minimal Ink',
    ThemeChoice.sunrise => 'Sunrise Momentum',
    ThemeChoice.highContrast => 'High Contrast',
    _ => name[0].toUpperCase() + name.substring(1),
  };
}

const featuredThemes = [
  ThemeChoice.energyPlayground,
  ThemeChoice.universe,
  ThemeChoice.deepSpace,
  ThemeChoice.aurora,
  ThemeChoice.minimalInk,
  ThemeChoice.sunrise,
  ThemeChoice.highContrast,
];

T? _byName<T extends Enum>(List<T> values, Object? name) {
  for (final value in values) {
    if (value.name == name) {
      return value;
    }
  }
  return null;
}

class Profile {
  const Profile({
    this.reduceMotion = false,
    this.soundEffects = false,
    this.haptics = false,
    this.compareWeeks = true,
    this.targetSessions = 2,
    this.focusWindow = 'Any time',
    this.focusBarrier,
    this.examDate,
    this.goal,
    this.dailyTargetMinutes = 30,
    this.themeChoice = ThemeChoice.energyPlayground,
    this.remindersEnabled = false,
    this.onboardingComplete = false,
    this.returnRemindersEnabled = true,
    this.rewardsEnabled = true,
    this.streaksEnabled = false,
    this.browserFreePledge = false,
    this.shieldAppsRequested = false,
    this.cloudSyncEnabled = false,
  });

  final bool reduceMotion;
  final bool soundEffects;
  final bool haptics;
  final bool compareWeeks;
  final int targetSessions;
  final String focusWindow;
  final String? focusBarrier;
  final String? examDate;
  final StudyGoal? goal;
  final int dailyTargetMinutes;
  final ThemeChoice themeChoice;
  final bool remindersEnabled;
  final bool onboardingComplete;

  /// Show a calm "welcome back" screen when the user returns during a session.
  final bool returnRemindersEnabled;

  /// Optional points and milestones (Part 09). Streaks are off by default.
  final bool rewardsEnabled;
  final bool streaksEnabled;

  /// A voluntary self-commitment, not enforced by the app (Part 12).
  final bool browserFreePledge;

  /// Request app shielding when the platform supports it (Part 11).
  final bool shieldAppsRequested;

  /// Explicit opt-in to cloud sync (Part 13).
  final bool cloudSyncEnabled;

  Profile copyWith({
    bool? reduceMotion,
    bool? soundEffects,
    bool? haptics,
    bool? compareWeeks,
    int? targetSessions,
    String? focusWindow,
    String? focusBarrier,
    String? examDate,
    StudyGoal? goal,
    int? dailyTargetMinutes,
    ThemeChoice? themeChoice,
    bool? remindersEnabled,
    bool? onboardingComplete,
    bool? returnRemindersEnabled,
    bool? rewardsEnabled,
    bool? streaksEnabled,
    bool? browserFreePledge,
    bool? shieldAppsRequested,
    bool? cloudSyncEnabled,
  }) {
    return Profile(
      reduceMotion: reduceMotion ?? this.reduceMotion,
      soundEffects: soundEffects ?? this.soundEffects,
      haptics: haptics ?? this.haptics,
      compareWeeks: compareWeeks ?? this.compareWeeks,
      targetSessions: targetSessions ?? this.targetSessions,
      focusWindow: focusWindow ?? this.focusWindow,
      focusBarrier: focusBarrier ?? this.focusBarrier,
      examDate: examDate ?? this.examDate,
      goal: goal ?? this.goal,
      dailyTargetMinutes: dailyTargetMinutes ?? this.dailyTargetMinutes,
      themeChoice: themeChoice ?? this.themeChoice,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      returnRemindersEnabled:
          returnRemindersEnabled ?? this.returnRemindersEnabled,
      rewardsEnabled: rewardsEnabled ?? this.rewardsEnabled,
      streaksEnabled: streaksEnabled ?? this.streaksEnabled,
      browserFreePledge: browserFreePledge ?? this.browserFreePledge,
      shieldAppsRequested: shieldAppsRequested ?? this.shieldAppsRequested,
      cloudSyncEnabled: cloudSyncEnabled ?? this.cloudSyncEnabled,
    );
  }

  Map<String, Object?> toJson() => {
    'reduceMotion': reduceMotion,
    'soundEffects': soundEffects,
    'haptics': haptics,
    'compareWeeks': compareWeeks,
    'targetSessions': targetSessions,
    'focusWindow': focusWindow,
    'focusBarrier': focusBarrier,
    'examDate': examDate,
    'goal': goal?.name,
    'dailyTargetMinutes': dailyTargetMinutes,
    'themeChoice': themeChoice.name,
    'remindersEnabled': remindersEnabled,
    'onboardingComplete': onboardingComplete,
    'returnRemindersEnabled': returnRemindersEnabled,
    'rewardsEnabled': rewardsEnabled,
    'streaksEnabled': streaksEnabled,
    'browserFreePledge': browserFreePledge,
    'shieldAppsRequested': shieldAppsRequested,
    'cloudSyncEnabled': cloudSyncEnabled,
  };

  factory Profile.fromJson(Map<String, Object?> json) {
    final target = json['dailyTargetMinutes'];
    return Profile(
      reduceMotion: json['reduceMotion'] == true,
      soundEffects: json['soundEffects'] == true,
      haptics: json['haptics'] == true,
      compareWeeks: json['compareWeeks'] != false,
      targetSessions: json['targetSessions'] is int
          ? (json['targetSessions'] as int).clamp(1, 6).toInt()
          : 2,
      focusWindow: json['focusWindow'] is String
          ? json['focusWindow'] as String
          : 'Any time',
      focusBarrier: json['focusBarrier'] is String
          ? json['focusBarrier'] as String
          : null,
      examDate: json['examDate'] is String ? json['examDate'] as String : null,
      goal: _byName(StudyGoal.values, json['goal']),
      dailyTargetMinutes: target is int ? target.clamp(5, 480).toInt() : 30,
      themeChoice:
          _byName(ThemeChoice.values, json['themeChoice']) ??
          ThemeChoice.energyPlayground,
      remindersEnabled: json['remindersEnabled'] == true,
      onboardingComplete: json['onboardingComplete'] == true,
      returnRemindersEnabled: json['returnRemindersEnabled'] != false,
      rewardsEnabled: json['rewardsEnabled'] != false,
      streaksEnabled: json['streaksEnabled'] == true,
      browserFreePledge: json['browserFreePledge'] == true,
      shieldAppsRequested: json['shieldAppsRequested'] == true,
      cloudSyncEnabled: json['cloudSyncEnabled'] == true,
    );
  }
}
