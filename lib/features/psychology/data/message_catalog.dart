import '../domain/recommendation_engine.dart';

/// Reviewed supportive copy. No shame, no diagnosis, no peer comparison,
/// no unsupported claims. Edit wording here only after review.
class MessageCatalog {
  MessageCatalog._();

  static String forRecommendation(RecommendationKind kind) {
    switch (kind) {
      case RecommendationKind.deepFocus:
        return 'You feel ready. A 25-minute session is a good fit, or go longer if you like.';
      case RecommendationKind.standard:
        return 'A 25-minute session is a steady place to start.';
      case RecommendationKind.minimum:
        return 'A short 10-minute session still counts. Resting is a fine choice too.';
      case RecommendationKind.smallerTask:
        return 'Try a smaller piece of the task for 10 minutes. A few slow breaths can help first.';
      case RecommendationKind.shortReset:
        return 'A short session can make it easier to get back in. Ten minutes is plenty.';
    }
  }

  static const List<String> returnMessages = [
    'Welcome back. You are still on track. Return when you are ready.',
    'Scrolling gives relief for 30 seconds. Progress gives confidence for years.',
    'You can begin again in the next 10 seconds.',
    'Choose the smallest possible comeback: five more minutes.',
  ];

  static String returnMessage(int index) =>
      returnMessages[index % returnMessages.length];

  static const String breathing =
      'Take three slow breaths: in through the nose, out through the mouth.';

  static const String freshStart =
      'No shame. Let\u2019s rebuild with one 10-minute session.';

  static String afterEarlyEnd(int minutes) =>
      'No problem. You focused for $minutes minutes. Starting again is what counts.';
}
