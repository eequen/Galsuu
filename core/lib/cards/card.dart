import 'suit.dart';
import 'rank.dart';

/// A playing card with a suit and rank.
/// Immutable and comparable for sorting.
class Card implements Comparable<Card> {
  final Suit suit;
  final Rank rank;

  const Card(this.suit, this.rank);

  /// Creates a card from a 0-51 index (suit * 13 + rank).
  factory Card.fromIndex(int index) {
    if (index < 0 || index >= 52) {
      throw ArgumentError('Index must be between 0 and 51');
    }
    final suitIndex = index ~/ 13;
    final rankIndex = index % 13;
    return Card(Suit.values[suitIndex], Rank.values[rankIndex]);
  }

  /// Unique index 0-51 for the card.
  int get index => suit.index * 13 + rank.index;

  /// Short display string like "A♦" or "10♠".
  String get shortName => '${rank.symbol}${suit.symbol}';

  /// Full name like "Ace of Diamonds".
  String get fullName => '${rank.name} of ${suit.name}';

  @override
  int compareTo(Card other) {
    // Sort by rank high to low, then suit high to low (for tiebreaks)
    final rankCompare = other.rank.highValue.compareTo(rank.highValue);
    if (rankCompare != 0) return rankCompare;
    return other.suit.tiebreakOrder.compareTo(suit.tiebreakOrder);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Card && runtimeType == other.runtimeType && suit == other.suit && rank == other.rank;

  @override
  int get hashCode => suit.hashCode ^ rank.hashCode;

  @override
  String toString() => shortName;
}