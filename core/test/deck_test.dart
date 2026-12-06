import 'package:test/test.dart';

import 'package:galsuu_core/cards.dart';

void main() {
  group('Deck', () {
    test('newDeck has 52 unique cards', () {
      final deck = Deck.newDeck();
      expect(deck.remainingCount, 52);
      final seen = <int>{};
      for (final card in deck.cards) {
        expect(seen.add(card.index), true, reason: 'Duplicate card: $card');
      }
    });

    test('newDeck is ordered A♦ to 2♣', () {
      final deck = Deck.newDeck();
      expect(deck.cards.first, const Card(Suit.diamonds, Rank.ace));
      expect(deck.cards.last, const Card(Suit.clubs, Rank.two));
    });

    test('shuffle produces different order', () {
      final deck = Deck.newDeck();
      final shuffled = deck.shuffle();
      expect(shuffled.remainingCount, 52);
      // Very unlikely to be same order
      expect(shuffled.cards, isNot(equals(deck.cards)));
    });

    test('shuffle preserves all cards', () {
      final deck = Deck.newDeck();
      final shuffled = deck.shuffle();
      final seen = <int>{};
      for (final card in shuffled.cards) {
        expect(seen.add(card.index), true);
      }
      expect(seen.length, 52);
    });

    test('deal returns correct cards and remaining deck', () {
      final deck = Deck.newDeck();
      final result = deck.deal(5);
      expect(result.dealt.length, 5);
      expect(result.remaining.remainingCount, 47);
      expect(result.dealt.first, const Card(Suit.diamonds, Rank.ace));
    });

    test('dealOne returns one card and remaining deck', () {
      final deck = Deck.newDeck();
      final result = deck.dealOne();
      expect(result.card, const Card(Suit.diamonds, Rank.ace));
      expect(result.remaining.remainingCount, 51);
    });

    test('deal throws on invalid count', () {
      final deck = Deck.newDeck();
      expect(() => deck.deal(-1), throwsArgumentError);
      expect(() => deck.deal(53), throwsArgumentError);
    });

    test('dealOne throws when deck is empty', () {
      final deck = Deck.newDeck();
      // Deal all 52 cards
      var remaining = deck;
      for (var i = 0; i < 52; i++) {
        final result = remaining.dealOne();
        remaining = result.remaining;
      }
      // Now deck is empty, next dealOne should throw
      expect(() => remaining.dealOne(), throwsStateError);
    });

    test('fromCards validates deck size', () {
      expect(() => Deck.fromCards([]), throwsArgumentError);
      expect(() => Deck.fromCards(Deck.newDeck().cards), returnsNormally);
    });

    test('fromCards rejects duplicates', () {
      final cards = List<Card>.from(Deck.newDeck().cards);
      cards.add(cards.first); // duplicate (now 53 cards)
      cards.removeAt(1); // remove the second card (index 1), keeping the duplicate at the end
      expect(cards.length, 52);
      expect(() => Deck.fromCards(cards), throwsArgumentError);
    });

    test('fromCards rejects a deck missing a card but with a duplicate', () {
      final cards = List<Card>.from(Deck.newDeck().cards);
      cards[0] = cards[1]; // A♦ replaced by K♦, now two K♦
      expect(() => Deck.fromCards(cards), throwsArgumentError);
    });
  });
}