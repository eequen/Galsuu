import 'package:test/test.dart';

import 'package:galsuu_core/cards.dart';

void main() {
  group('Suit', () {
    test('tiebreak order is diamonds > hearts > spades > clubs', () {
      expect(Suit.diamonds.tiebreakOrder, 4);
      expect(Suit.hearts.tiebreakOrder, 3);
      expect(Suit.spades.tiebreakOrder, 2);
      expect(Suit.clubs.tiebreakOrder, 1);
    });

    test('isRed returns correct values', () {
      expect(Suit.diamonds.isRed, true);
      expect(Suit.hearts.isRed, true);
      expect(Suit.spades.isRed, false);
      expect(Suit.clubs.isRed, false);
    });

    test('symbol returns correct unicode', () {
      expect(Suit.diamonds.symbol, '♦');
      expect(Suit.hearts.symbol, '♥');
      expect(Suit.spades.symbol, '♠');
      expect(Suit.clubs.symbol, '♣');
    });
  });

  group('Rank', () {
    test('highValue returns correct values', () {
      expect(Rank.ace.highValue, 14);
      expect(Rank.king.highValue, 13);
      expect(Rank.queen.highValue, 12);
      expect(Rank.jack.highValue, 11);
      expect(Rank.ten.highValue, 10);
      expect(Rank.two.highValue, 2);
    });

    test('lowValue returns 1 for Ace, highValue for others', () {
      expect(Rank.ace.lowValue, 1);
      expect(Rank.king.lowValue, 13);
      expect(Rank.two.lowValue, 2);
    });

    test('nextLower and nextHigher work correctly', () {
      expect(Rank.ace.nextLower, Rank.king);
      expect(Rank.king.nextHigher, Rank.ace);
      expect(Rank.two.nextLower, null);
      expect(Rank.ace.nextHigher, null);
    });

    test('symbol returns correct string', () {
      expect(Rank.ace.symbol, 'A');
      expect(Rank.king.symbol, 'K');
      expect(Rank.ten.symbol, '10');
      expect(Rank.two.symbol, '2');
    });
  });

  group('Card', () {
    test('fromIndex creates correct cards', () {
      expect(Card.fromIndex(0), const Card(Suit.diamonds, Rank.ace));
      expect(Card.fromIndex(12), const Card(Suit.diamonds, Rank.two));
      expect(Card.fromIndex(13), const Card(Suit.hearts, Rank.ace));
      expect(Card.fromIndex(51), const Card(Suit.clubs, Rank.two));
    });

    test('fromIndex throws on invalid index', () {
      expect(() => Card.fromIndex(-1), throwsArgumentError);
      expect(() => Card.fromIndex(52), throwsArgumentError);
    });

    test('index returns correct value', () {
      expect(const Card(Suit.diamonds, Rank.ace).index, 0);
      expect(const Card(Suit.clubs, Rank.two).index, 51);
    });

    test('shortName returns correct string', () {
      expect(const Card(Suit.diamonds, Rank.ace).shortName, 'A♦');
      expect(const Card(Suit.spades, Rank.ten).shortName, '10♠');
    });

    test('compareTo sorts by rank then suit', () {
      final cards = [
        const Card(Suit.clubs, Rank.ace),
        const Card(Suit.diamonds, Rank.ace),
        const Card(Suit.hearts, Rank.king),
        const Card(Suit.spades, Rank.king),
      ];
      cards.sort();
      // Should be: A♦, A♣, K♥, K♠ (high to low rank, then high to low suit)
      expect(cards[0], const Card(Suit.diamonds, Rank.ace));
      expect(cards[1], const Card(Suit.clubs, Rank.ace));
      expect(cards[2], const Card(Suit.hearts, Rank.king));
      expect(cards[3], const Card(Suit.spades, Rank.king));
    });

    test('equality works correctly', () {
      expect(const Card(Suit.diamonds, Rank.ace), const Card(Suit.diamonds, Rank.ace));
      expect(const Card(Suit.diamonds, Rank.ace) == const Card(Suit.hearts, Rank.ace), false);
    });
  });
}