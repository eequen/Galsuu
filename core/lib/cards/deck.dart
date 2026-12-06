import 'dart:math';

import 'card.dart';
import 'suit.dart';
import 'rank.dart';

/// A standard 52-card deck with secure shuffle.
/// One deck per round, dealt from the top (index 0).
class Deck {
  final List<Card> _cards;

  Deck._(this._cards);

  /// Creates a new ordered deck (Ace of Diamonds to 2 of Clubs).
  factory Deck.newDeck() {
    final cards = <Card>[];
    for (final suit in Suit.values) {
      for (final rank in Rank.values) {
        cards.add(Card(suit, rank));
      }
    }
    return Deck._(cards);
  }

  /// Creates a deck from a specific card order (for testing/replay).
  factory Deck.fromCards(List<Card> cards) {
    if (cards.length != 52) {
      throw ArgumentError('Deck must have exactly 52 cards');
    }
    // Verify no duplicates
    final seen = <int>{};
    for (final card in cards) {
      if (!seen.add(card.index)) {
        throw ArgumentError('Duplicate card in deck: $card');
      }
    }
    return Deck._(List.from(cards));
  }

  /// Returns a shuffled copy of this deck using a cryptographically secure RNG.
  Deck shuffle({Random? random}) {
    final rng = random ?? Random.secure();
    final shuffled = List<Card>.from(_cards);
    for (var i = shuffled.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final temp = shuffled[i];
      shuffled[i] = shuffled[j];
      shuffled[j] = temp;
    }
    return Deck._(shuffled);
  }

  /// Deals the specified number of cards from the top of the deck.
  /// Returns a list of dealt cards and the remaining deck.
  ({List<Card> dealt, Deck remaining}) deal(int count) {
    if (count < 0 || count > _cards.length) {
      throw ArgumentError('Cannot deal $count cards from deck of ${_cards.length}');
    }
    final dealt = _cards.take(count).toList();
    final remaining = Deck._(_cards.skip(count).toList());
    return (dealt: dealt, remaining: remaining);
  }

  /// Deals one card from the top.
  ({Card card, Deck remaining}) dealOne() {
    if (_cards.isEmpty) {
      throw StateError('Cannot deal from empty deck');
    }
    final card = _cards.first;
    final remaining = Deck._(_cards.skip(1).toList());
    return (card: card, remaining: remaining);
  }

  /// Number of cards remaining in the deck.
  int get remainingCount => _cards.length;

  /// Whether the deck is empty.
  bool get isEmpty => _cards.isEmpty;

  /// Returns an unmodifiable view of the cards (for inspection only).
  List<Card> get cards => List.unmodifiable(_cards);

  @override
  String toString() => 'Deck(remaining: ${_cards.length})';
}