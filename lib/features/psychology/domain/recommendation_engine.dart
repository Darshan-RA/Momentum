import 'session_context.dart';

enum RecommendationKind {
  deepFocus,
  standard,
  minimum,
  smallerTask,
  shortReset,
}

class Recommendation {
  const Recommendation({
    required this.kind,
    required this.minutes,
    this.alternateMinutes,
    this.offersRest = false,
  });

  final RecommendationKind kind;
  final int minutes;
  final int? alternateMinutes;

  /// True when "rest for now" should be offered as an equal choice.
  final bool offersRest;
}

/// Pure, deterministic rules. Suggestions only: the user can always override.
class RecommendationEngine {
  RecommendationEngine._();

  static Recommendation recommend(SessionContext c) {
    switch (c.feeling) {
      case FeelingState.stressed:
        return const Recommendation(
          kind: RecommendationKind.smallerTask,
          minutes: 10,
          offersRest: true,
        );
      case FeelingState.tired:
        return const Recommendation(
          kind: RecommendationKind.minimum,
          minutes: 10,
          offersRest: true,
        );
      case FeelingState.ready:
        if (c.recentEarlyEnds < 2) {
          return const Recommendation(
            kind: RecommendationKind.deepFocus,
            minutes: 25,
            alternateMinutes: 50,
          );
        }
      case FeelingState.okay:
      case null:
        break;
    }
    if (c.recentEarlyEnds >= 2) {
      return const Recommendation(
        kind: RecommendationKind.shortReset,
        minutes: 10,
      );
    }
    return const Recommendation(kind: RecommendationKind.standard, minutes: 25);
  }
}
