import '../cards/card.dart';
import '../cards/rank.dart';
import 'hand_rank.dart';

/// Evaluates 3-card poker hands (standard 3-card order).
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

    // Check for flush
    final isFlush = sorted.every((c) => c.suit == sorted.first.suit);

    // Check for straight (including ace-low)
    final straightInfo = _checkStraight(sorted);
    final isStraight = straightInfo.isStraight;
    final straightHighCard = straightInfo.highCard;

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

    // Straight flush
    if (isStraight && isFlush) {
      final straightCards = _getStraightCards(sorted, straightHighCard!);
      return HandResult3(HandRank3.straightFlush, straightCards, []);
    }

    // Trio (3 of a kind)
    if (counts[0] == 3) {
      return HandResult3(HandRank3.trio, groups[0], []);
    }

    // Straight
    if (isStraight) {
      final straightCards = _getStraightCards(sorted, straightHighCard!);
      return HandResult3(HandRank3.straight, straightCards, []);
    }

    // Flush
    if (isFlush) {
      return HandResult3(HandRank3.flush, sorted, []);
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

  /// Checks for a straight (including A-2-3).
  /// Returns (isStraight, highCardOfStraight).
  ({bool isStraight, Rank? highCard}) _checkStraight(List<Card> sorted) {
    // Check normal straight
    var isNormalStraight = true;
    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i].rank.highValue != sorted[i - 1].rank.highValue - 1) {
        isNormalStraight = false;
        break;
      }
    }
    if (isNormalStraight) {
      return (isStraight: true, highCard: sorted.first.rank);
    }

    // Check ace-low straight (A-2-3)
    if (sorted[0].rank == Rank.ace &&
        sorted[1].rank == Rank.three &&
        sorted[2].rank == Rank.two) {
      return (isStraight: true, highCard: Rank.three); // 3-high straight
    }

    return (isStraight: false, highCard: null);
  }

  /// Gets the 3 cards that form the straight, in correct order.
  List<Card> _getStraightCards(List<Card> sorted, Rank highCard) {
    if (highCard == Rank.three) {
      // Ace-low straight: A, 3, 2 -> for comparison: 3, 2, A (Ace low)
      final byRank = <Rank, Card>{for (final c in sorted) c.rank: c};
      return [
        byRank[Rank.three]!,
        byRank[Rank.two]!,
        byRank[Rank.ace]!,
      ];
    }
    // Normal straight: already sorted high to low
    return sorted;
  }
}