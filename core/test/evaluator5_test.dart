import 'package:test/test.dart';

import 'package:galsuu_core/cards.dart';
import 'package:galsuu_core/evaluators.dart';

void main() {
  group('Evaluator5', () {
    final evaluator = Evaluator5();

    // Helper to create cards easily
    Card c(Suit suit, Rank rank) => Card(suit, rank);

    group('Straight Flush', () {
      test('royal flush', () {
        final hand = [c(Suit.diamonds, Rank.ace), c(Suit.diamonds, Rank.king), c(Suit.diamonds, Rank.queen), c(Suit.diamonds, Rank.jack), c(Suit.diamonds, Rank.ten)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.straightFlush);
        expect(result.mainCards.length, 5);
      });

      test('straight flush 9-high', () {
        final hand = [c(Suit.hearts, Rank.nine), c(Suit.hearts, Rank.eight), c(Suit.hearts, Rank.seven), c(Suit.hearts, Rank.six), c(Suit.hearts, Rank.five)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.straightFlush);
        expect(result.mainCards.first.rank, Rank.nine);
      });

      test('ace-low straight flush (5-high)', () {
        final hand = [c(Suit.spades, Rank.ace), c(Suit.spades, Rank.five), c(Suit.spades, Rank.four), c(Suit.spades, Rank.three), c(Suit.spades, Rank.two)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.straightFlush);
        // High card should be 5
        expect(result.mainCards.first.rank, Rank.five);
      });
    });

    group('Quads', () {
      test('quad aces with king kicker', () {
        final hand = [c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.ace), c(Suit.clubs, Rank.ace), c(Suit.diamonds, Rank.king)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.quads);
        expect(result.mainCards.length, 4);
        expect(result.kickers.length, 1);
        expect(result.kickers.first.rank, Rank.king);
      });

      test('quad twos with ace kicker', () {
        final hand = [c(Suit.diamonds, Rank.two), c(Suit.hearts, Rank.two), c(Suit.spades, Rank.two), c(Suit.clubs, Rank.two), c(Suit.diamonds, Rank.ace)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.quads);
        expect(result.mainCards.first.rank, Rank.two);
      });
    });

    group('Full House', () {
      test('aces full of kings', () {
        final hand = [c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.ace), c(Suit.diamonds, Rank.king), c(Suit.hearts, Rank.king)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.fullHouse);
        expect(result.mainCards.length, 3); // trio
        expect(result.kickers.length, 2); // pair
        expect(result.mainCards.first.rank, Rank.ace);
      });

      test('fives full of twos', () {
        final hand = [c(Suit.diamonds, Rank.five), c(Suit.hearts, Rank.five), c(Suit.spades, Rank.five), c(Suit.diamonds, Rank.two), c(Suit.hearts, Rank.two)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.fullHouse);
        expect(result.mainCards.first.rank, Rank.five);
      });
    });

    group('Flush', () {
      test('diamond flush', () {
        final hand = [c(Suit.diamonds, Rank.ace), c(Suit.diamonds, Rank.queen), c(Suit.diamonds, Rank.ten), c(Suit.diamonds, Rank.seven), c(Suit.diamonds, Rank.two)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.flush);
        expect(result.mainCards.length, 5);
      });

      test('flush sorted high to low', () {
        final hand = [c(Suit.hearts, Rank.five), c(Suit.hearts, Rank.ace), c(Suit.hearts, Rank.three), c(Suit.hearts, Rank.king), c(Suit.hearts, Rank.ten)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.flush);
        expect(result.mainCards[0].rank, Rank.ace);
        expect(result.mainCards[1].rank, Rank.king);
        expect(result.mainCards[2].rank, Rank.ten);
        expect(result.mainCards[3].rank, Rank.five);
        expect(result.mainCards[4].rank, Rank.three);
      });
    });

    group('Straight', () {
      test('broadway straight (A-high)', () {
        final hand = [c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.king), c(Suit.spades, Rank.queen), c(Suit.clubs, Rank.jack), c(Suit.diamonds, Rank.ten)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.straight);
        expect(result.mainCards.first.rank, Rank.ace);
      });

      test('9-high straight', () {
        final hand = [c(Suit.diamonds, Rank.nine), c(Suit.hearts, Rank.eight), c(Suit.spades, Rank.seven), c(Suit.clubs, Rank.six), c(Suit.diamonds, Rank.five)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.straight);
        expect(result.mainCards.first.rank, Rank.nine);
      });

      test('ace-low straight (5-high, wheel)', () {
        final hand = [c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.five), c(Suit.spades, Rank.four), c(Suit.clubs, Rank.three), c(Suit.diamonds, Rank.two)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.straight);
        // High card should be 5 (not ace)
        expect(result.mainCards.first.rank, Rank.five);
        expect(result.mainCards.last.rank, Rank.ace);
      });

      test('ace-low straight with mixed suits', () {
        final hand = [c(Suit.spades, Rank.ace), c(Suit.clubs, Rank.five), c(Suit.diamonds, Rank.four), c(Suit.hearts, Rank.three), c(Suit.spades, Rank.two)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.straight);
        expect(result.mainCards.first.rank, Rank.five);
      });
    });

    group('Trio (Three of a Kind)', () {
      test('trip aces with K, Q kickers', () {
        final hand = [c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.ace), c(Suit.diamonds, Rank.king), c(Suit.hearts, Rank.queen)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.trio);
        expect(result.mainCards.length, 3);
        expect(result.kickers.length, 2);
        expect(result.kickers[0].rank, Rank.king);
        expect(result.kickers[1].rank, Rank.queen);
      });

      test('trip twos', () {
        final hand = [c(Suit.diamonds, Rank.two), c(Suit.hearts, Rank.two), c(Suit.spades, Rank.two), c(Suit.clubs, Rank.ace), c(Suit.diamonds, Rank.king)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.trio);
        expect(result.mainCards.first.rank, Rank.two);
      });
    });

    group('Two Pair', () {
      test('aces and kings with queen kicker', () {
        final hand = [c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.king), c(Suit.clubs, Rank.king), c(Suit.diamonds, Rank.queen)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.twoPair);
        expect(result.mainCards.length, 4); // two pairs
        expect(result.kickers.length, 1);
        // High pair first (aces), then low pair (kings)
        expect(result.mainCards[0].rank, Rank.ace);
        expect(result.mainCards[2].rank, Rank.king);
      });

      test('queens and jacks', () {
        final hand = [c(Suit.diamonds, Rank.queen), c(Suit.hearts, Rank.queen), c(Suit.spades, Rank.jack), c(Suit.clubs, Rank.jack), c(Suit.diamonds, Rank.ten)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.twoPair);
        expect(result.mainCards[0].rank, Rank.queen);
        expect(result.mainCards[2].rank, Rank.jack);
      });
    });

    group('Pair', () {
      test('pair of aces', () {
        final hand = [c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.king), c(Suit.clubs, Rank.queen), c(Suit.diamonds, Rank.jack)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.pair);
        expect(result.mainCards.length, 2);
        expect(result.kickers.length, 3);
        expect(result.kickers[0].rank, Rank.king);
        expect(result.kickers[1].rank, Rank.queen);
        expect(result.kickers[2].rank, Rank.jack);
      });

      test('pair of twos', () {
        final hand = [c(Suit.diamonds, Rank.two), c(Suit.hearts, Rank.two), c(Suit.spades, Rank.ace), c(Suit.clubs, Rank.king), c(Suit.diamonds, Rank.queen)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.pair);
        expect(result.mainCards.first.rank, Rank.two);
      });
    });

    group('High Card', () {
      test('ace high', () {
        final hand = [c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.queen), c(Suit.spades, Rank.ten), c(Suit.clubs, Rank.seven), c(Suit.diamonds, Rank.two)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.highCard);
        expect(result.mainCards.isEmpty, true);
        expect(result.kickers.length, 5);
        expect(result.kickers[0].rank, Rank.ace);
      });

      test('king high', () {
        final hand = [c(Suit.diamonds, Rank.king), c(Suit.hearts, Rank.jack), c(Suit.spades, Rank.nine), c(Suit.clubs, Rank.six), c(Suit.diamonds, Rank.three)];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank5.highCard);
        expect(result.kickers[0].rank, Rank.king);
      });
    });

    group('Invalid input', () {
      test('throws on not 5 cards', () {
        expect(() => evaluator.evaluate([]), throwsArgumentError);
        expect(() => evaluator.evaluate([c(Suit.diamonds, Rank.ace)]), throwsArgumentError);
        expect(() => evaluator.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.king), c(Suit.spades, Rank.queen), c(Suit.clubs, Rank.jack), c(Suit.diamonds, Rank.ten), c(Suit.hearts, Rank.nine)]), throwsArgumentError);
      });
    });
  });
}