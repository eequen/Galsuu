import '../cards/card.dart';

/// Hand ranks for 5-card poker hands.
/// Ordered from lowest to highest.
enum HandRank5 {
  highCard,
  pair,
  twoPair,
  trio,
  straight,
  flush,
  fullHouse,
  quads,
  straightFlush;

  /// Returns the rank value for comparison (higher is better).
  int get value => index;
}

/// Hand ranks for 3-card poker hands.
/// Ordered from lowest to highest (standard 3-card order).
enum HandRank3 {
  highCard,
  pair,
  flush,
  straight,
  trio,
  straightFlush;

  /// Returns the rank value for comparison (higher is better).
  int get value => index;
}

/// Result of evaluating a hand.
/// Contains the rank and the significant cards for tiebreaking.
sealed class HandResult {
  const HandResult();
}

/// 5-card hand result.
class HandResult5 extends HandResult {
  final HandRank5 rank;
  /// Main cards that define the hand (e.g., the pair cards, the straight cards, etc.)
  final List<Card> mainCards;
  /// Kicker cards for tiebreaking, sorted high to low.
  final List<Card> kickers;

  const HandResult5(this.rank, this.mainCards, this.kickers);

  /// All significant cards in comparison order: main cards first, then kickers.
  List<Card> get comparisonCards => [...mainCards, ...kickers];

  @override
  String toString() => 'HandResult5($rank, main: $mainCards, kickers: $kickers)';
}

/// 3-card hand result.
class HandResult3 extends HandResult {
  final HandRank3 rank;
  /// Main cards that define the hand.
  final List<Card> mainCards;
  /// Kicker cards for tiebreaking, sorted high to low.
  final List<Card> kickers;

  const HandResult3(this.rank, this.mainCards, this.kickers);

  List<Card> get comparisonCards => [...mainCards, ...kickers];

  @override
  String toString() => 'HandResult3($rank, main: $mainCards, kickers: $kickers)';
}