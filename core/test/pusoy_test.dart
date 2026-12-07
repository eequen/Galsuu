import 'package:test/test.dart';

import 'package:galsuu_core/cards.dart';
import 'package:galsuu_core/games.dart';

void main() {
  Card c(Suit suit, Rank rank) => Card(suit, rank);

  group('Pusoy arrangement', () {
    test('accepts a legal back >= middle >= front arrangement', () {
      final arrangement = PusoyArrangement(
        back: [
          c(Suit.diamonds, Rank.ace),
          c(Suit.hearts, Rank.ace),
          c(Suit.spades, Rank.ace),
          c(Suit.clubs, Rank.two),
          c(Suit.diamonds, Rank.two),
        ],
        middle: [
          c(Suit.hearts, Rank.king),
          c(Suit.spades, Rank.king),
          c(Suit.clubs, Rank.king),
          c(Suit.diamonds, Rank.five),
          c(Suit.hearts, Rank.four),
        ],
        front: [
          c(Suit.spades, Rank.queen),
          c(Suit.clubs, Rank.queen),
          c(Suit.diamonds, Rank.three),
        ],
      );
      expect(arrangement.isFoul, isFalse);
    });

    test('detects a foul when a back row is weaker than middle', () {
      final arrangement = PusoyArrangement(
        back: [
          c(Suit.diamonds, Rank.king),
          c(Suit.hearts, Rank.king),
          c(Suit.spades, Rank.king),
          c(Suit.clubs, Rank.two),
          c(Suit.diamonds, Rank.three),
        ],
        middle: [
          c(Suit.hearts, Rank.ace),
          c(Suit.spades, Rank.ace),
          c(Suit.clubs, Rank.ace),
          c(Suit.diamonds, Rank.queen),
          c(Suit.hearts, Rank.jack),
        ],
        front: [
          c(Suit.spades, Rank.five),
          c(Suit.clubs, Rank.five),
          c(Suit.diamonds, Rank.two),
        ],
      );
      expect(arrangement.isFoul, isTrue);
    });
  });

  group('Pusoy scoring', () {
    test('winning all rows against an opponent adds scoop bonus', () {
      final winner = PusoyArrangement(
        back: [
          c(Suit.diamonds, Rank.ace),
          c(Suit.hearts, Rank.ace),
          c(Suit.spades, Rank.ace),
          c(Suit.clubs, Rank.ace),
          c(Suit.diamonds, Rank.king),
        ],
        middle: [
          c(Suit.hearts, Rank.queen),
          c(Suit.spades, Rank.queen),
          c(Suit.clubs, Rank.queen),
          c(Suit.diamonds, Rank.jack),
          c(Suit.hearts, Rank.jack),
        ],
        front: [
          c(Suit.spades, Rank.ten),
          c(Suit.clubs, Rank.ten),
          c(Suit.diamonds, Rank.nine),
        ],
      );
      final loser = PusoyArrangement(
        back: [
          c(Suit.diamonds, Rank.two),
          c(Suit.hearts, Rank.two),
          c(Suit.spades, Rank.three),
          c(Suit.clubs, Rank.four),
          c(Suit.diamonds, Rank.five),
        ],
        middle: [
          c(Suit.hearts, Rank.five),
          c(Suit.spades, Rank.six),
          c(Suit.clubs, Rank.seven),
          c(Suit.diamonds, Rank.eight),
          c(Suit.hearts, Rank.nine),
        ],
        front: [
          c(Suit.spades, Rank.three),
          c(Suit.clubs, Rank.two),
          c(Suit.diamonds, Rank.ace),
        ],
      );
      expect(PusoyScoring.scorePair(winner, loser), 6);
    });
  });

  group('Pusoy naturals and match', () {
    test('natural detector rejects duplicate cards', () {
      expect(
        () => PusoyNaturalDetector.detector(
          List.filled(13, c(Suit.diamonds, Rank.two)),
        ),
        throwsArgumentError,
      );
    });
    test('overlapping straight and flush subsets are not separate naturals',
        () {
      final ranks = [
        Rank.two,
        Rank.two,
        Rank.three,
        Rank.four,
        Rank.five,
        Rank.six,
        Rank.seven,
        Rank.eight,
        Rank.nine,
        Rank.ten,
        Rank.jack,
        Rank.queen,
        Rank.king,
      ];
      final cards = [
        for (var i = 0; i < ranks.length; i++)
          c(Suit.values[i % Suit.values.length], ranks[i]),
      ];
      expect(PusoyNaturalDetector.detector(cards), isNull);
    });

    test('three flush natural requires disjoint rows covering all 13 cards',
        () {
      final cards = [
        c(Suit.diamonds, Rank.two),
        c(Suit.diamonds, Rank.three),
        c(Suit.diamonds, Rank.four),
        c(Suit.diamonds, Rank.six),
        c(Suit.diamonds, Rank.eight),
        c(Suit.hearts, Rank.two),
        c(Suit.hearts, Rank.four),
        c(Suit.hearts, Rank.five),
        c(Suit.hearts, Rank.seven),
        c(Suit.hearts, Rank.nine),
        c(Suit.spades, Rank.three),
        c(Suit.spades, Rank.six),
        c(Suit.spades, Rank.ten),
      ];
      expect(
        PusoyNaturalDetector.detector(cards)!.type,
        PusoyNatural.threeFlushes,
      );
    });

    test('dragon is detected below clean dragon', () {
      final cards = <Card>[
        for (final rank in Rank.values)
          c(
            rank == Rank.ace || rank == Rank.king
                ? Suit.diamonds
                : Suit.values[Rank.values.indexOf(rank) % 4],
            rank,
          ),
      ];
      expect(PusoyNaturalDetector.detector(cards)!.type, PusoyNatural.dragon);
    });

    test('six pairs is detected', () {
      final ranks = [
        Rank.ace,
        Rank.ace,
        Rank.king,
        Rank.king,
        Rank.queen,
        Rank.queen,
        Rank.jack,
        Rank.jack,
        Rank.ten,
        Rank.ten,
        Rank.nine,
        Rank.nine,
        Rank.two,
      ];
      final cards = [
        for (var i = 0; i < ranks.length; i++) c(Suit.values[i % 4], ranks[i]),
      ];
      expect(PusoyNaturalDetector.detector(cards)!.type, PusoyNatural.sixPairs);
    });

    test('banker rotates over 12 rounds', () {
      expect(PusoyMatch.bankerIndex(0, 0), 0);
      expect(PusoyMatch.bankerIndex(0, 11), 3);
      expect(PusoyMatch.bankerIndex(2, 11), 1);
    });
  });
}
