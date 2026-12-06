import '../cards/card.dart';
import '../cards/rank.dart';
import 'hand_rank.dart';

/// Evaluates 5-card poker hands.
/// Returns a HandResult5 with rank, main cards, and kickers.
class Evaluator5 {
  const Evaluator5();

  /// Evaluates exactly 5 cards.
  HandResult5 evaluate(List<Card> cards) {
    if (cards.length != 5) {
      throw ArgumentError('Evaluator5 requires exactly 5 cards, got ${cards.length}');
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
      return HandResult5(HandRank5.straightFlush, straightCards, []);
    }

    // Quads (4 of a kind)
    if (counts[0] == 4) {
      final quadsCards = groups[0];
      final kicker = groups[1];
      return HandResult5(HandRank5.quads, quadsCards, kicker);
    }

    // Full house
    if (counts[0] == 3 && counts[1] == 2) {
      final trioCards = groups[0];
      final pairCards = groups[1];
      return HandResult5(HandRank5.fullHouse, trioCards, pairCards);
    }

    // Flush
    if (isFlush) {
      return HandResult5(HandRank5.flush, sorted, []);
    }

    // Straight
    if (isStraight) {
      final straightCards = _getStraightCards(sorted, straightHighCard!);
      return HandResult5(HandRank5.straight, straightCards, []);
    }

    // Trio (3 of a kind)
    if (counts[0] == 3) {
      final trioCards = groups[0];
      final kickers = groups.skip(1).expand((g) => g).toList();
      return HandResult5(HandRank5.trio, trioCards, kickers);
    }

    // Two pair
    if (counts[0] == 2 && counts[1] == 2) {
      final highPair = groups[0];
      final lowPair = groups[1];
      final kicker = groups[2];
      // Main cards: both pairs, high pair first
      final mainCards = [...highPair, ...lowPair];
      return HandResult5(HandRank5.twoPair, mainCards, kicker);
    }

    // Pair
    if (counts[0] == 2) {
      final pairCards = groups[0];
      final kickers = groups.skip(1).expand((g) => g).toList();
      return HandResult5(HandRank5.pair, pairCards, kickers);
    }

    // High card
    return HandResult5(HandRank5.highCard, [], sorted);
  }

  /// Checks for a straight (including A-2-3-4-5).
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

    // Check ace-low straight (A-2-3-4-5)
    // Sorted order would be A, 5, 4, 3, 2
    if (sorted[0].rank == Rank.ace &&
        sorted[1].rank == Rank.five &&
        sorted[2].rank == Rank.four &&
        sorted[3].rank == Rank.three &&
        sorted[4].rank == Rank.two) {
      return (isStraight: true, highCard: Rank.five); // 5-high straight
    }

    return (isStraight: false, highCard: null);
  }

  /// Gets the 5 cards that form the straight, in correct order.
  List<Card> _getStraightCards(List<Card> sorted, Rank highCard) {
    if (highCard == Rank.five) {
      // Ace-low straight: A, 5, 4, 3, 2 (but sorted by rank for comparison)
      // For comparison, we want 5, 4, 3, 2, A (with Ace low)
      final byRank = <Rank, Card>{for (final c in sorted) c.rank: c};
      return [
        byRank[Rank.five]!,
        byRank[Rank.four]!,
        byRank[Rank.three]!,
        byRank[Rank.two]!,
        byRank[Rank.ace]!,
      ];
    }
    // Normal straight: already sorted high to low
    return sorted;
  }
}