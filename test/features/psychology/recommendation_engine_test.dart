import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/features/psychology/data/message_catalog.dart';
import 'package:momentum/features/psychology/domain/recommendation_engine.dart';
import 'package:momentum/features/psychology/domain/session_context.dart';

Recommendation rec(FeelingState? f, [int early = 0]) =>
    RecommendationEngine.recommend(
      SessionContext(feeling: f, recentEarlyEnds: early),
    );

void main() {
  test('every feeling maps to a fixed suggestion', () {
    expect(rec(FeelingState.ready).minutes, 25);
    expect(rec(FeelingState.ready).alternateMinutes, 50);
    expect(rec(FeelingState.ready).kind, RecommendationKind.deepFocus);
    expect(rec(FeelingState.okay).minutes, 25);
    expect(rec(FeelingState.tired).minutes, 10);
    expect(rec(FeelingState.tired).offersRest, isTrue);
    expect(rec(FeelingState.stressed).kind, RecommendationKind.smallerTask);
    expect(rec(null).kind, RecommendationKind.standard);
  });

  test(
    'repeated early ends lead to a shorter reset, never a longer session',
    () {
      expect(rec(null, 2).kind, RecommendationKind.shortReset);
      expect(rec(FeelingState.ready, 3).minutes, 10);
      expect(
        rec(FeelingState.stressed, 3).kind,
        RecommendationKind.smallerTask,
      );
    },
  );

  test('same input always gives the same output', () {
    expect(rec(FeelingState.tired).kind, rec(FeelingState.tired).kind);
  });

  test('copy avoids pressure, guilt and diagnosis', () {
    const banned = [
      'addict',
      'fail',
      'lazy',
      'behind',
      'ahead of you',
      'disorder',
    ];
    final all = [
      for (final k in RecommendationKind.values)
        MessageCatalog.forRecommendation(k),
      ...MessageCatalog.returnMessages,
      MessageCatalog.freshStart,
      MessageCatalog.afterEarlyEnd(3),
      MessageCatalog.breathing,
    ].map((s) => s.toLowerCase());
    for (final text in all) {
      for (final word in banned) {
        expect(
          text.contains(word),
          isFalse,
          reason: '"$text" contains "$word"',
        );
      }
    }
  });
}
