import '../cards/card.dart';
import '../cards/rank.dart';
import 'hand_rank.dart';

/// Evaluates 3-card poker hands (simplified: high card, pair, trio).
/// Returns a HandResult3 with rank, main cards, and kickers.
class Evaluator3 {
  const Evaluator3();

  /// Evaluates exactly 3 cards.
  HandResult3 evaluate(List<Card> cards) {
    if (cards.length != 3) {
      throw ArgumentError('Evaluator3 requires exactly 3 cards, got ${cards.length}');
    }

    // Sort cards by rank (high to low), then suit (high to low) for tiebreaking
    final sorted = [...cards]..sort((a, b) => a.compareTo(b));

    // Count ranks
    final rankCounts = <Rank, List<Card>>{};
    for (final card in sorted) {
      rankCounts.putIfAbsent(card.rank, () => []).add(card);
    }

    // Sort by count (descending), then by rank (descending)
    final groups = rankCounts.values.toList()
      ..sort((a, b) {
        final countCompare = b.length.compareTo(a.length);
        if (countCompare != 0) return countCompare;
        return b.first.rank.highValue.compareTo(a.first.rank.highValue);
      });

    final counts = groups.map((g) => g.length).toList();

    // Trio (3 of a kind)
    if (counts[0] == 3) {
      return HandResult3(HandRank3.trio, groups[0], []);
    }

    // Pair
    if (counts[0] == 2) {
      final pairCards = groups[0];
      final kicker = groups[1];
      return HandResult3(HandRank3.pair, pairCards, kicker);
    }

    // High card
    return HandResult3(HandRank3.highCard, [], sorted);
  }
}