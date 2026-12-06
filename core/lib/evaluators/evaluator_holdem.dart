import '../cards/card.dart';
import 'evaluator5.dart';
import 'hand_rank.dart';

/// Evaluates Texas Hold'em hands by choosing the best five cards from seven.
class HoldemEvaluator {
  const HoldemEvaluator();

  static HandResult5 evaluate(List<Card> cards) {
    if (cards.length != 7) {
      throw ArgumentError(
          'Texas Holdem evaluation requires exactly 7 cards, got ${cards.length}');
    }
    const evaluator = Evaluator5();
    HandResult5? best;
    for (var a = 0; a < cards.length - 4; a++) {
      for (var b = a + 1; b < cards.length - 3; b++) {
        for (var c = b + 1; c < cards.length - 2; c++) {
          for (var d = c + 1; d < cards.length - 1; d++) {
            for (var e = d + 1; e < cards.length; e++) {
              final result = evaluator.evaluate([
                cards[a],
                cards[b],
                cards[c],
                cards[d],
                cards[e],
              ]);
              if (best == null || compareResults(result, best) > 0) {
                best = result;
              }
            }
          }
        }
      }
    }
    return best!;
  }

  static int compareResults(HandResult5 a, HandResult5 b) {
    final rank = a.rank.value.compareTo(b.rank.value);
    if (rank != 0) return rank;
    for (var i = 0; i < a.mainCards.length; i++) {
      final value =
          a.mainCards[i].rank.highValue.compareTo(b.mainCards[i].rank.highValue);
      if (value != 0) return value;
    }
    for (var i = 0; i < a.kickers.length; i++) {
      final value =
          a.kickers[i].rank.highValue.compareTo(b.kickers[i].rank.highValue);
      if (value != 0) return value;
    }
    return a.comparisonCards.first.suit.tiebreakOrder
        .compareTo(b.comparisonCards.first.suit.tiebreakOrder);
  }
}
