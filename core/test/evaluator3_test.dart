import 'package:test/test.dart';

import 'package:galsuu_core/cards.dart';
import 'package:galsuu_core/evaluators.dart';

void main() {
  group('Evaluator3', () {
    final evaluator = Evaluator3();

    // Helper to create cards easily
    Card c(Suit suit, Rank rank) => Card(suit, rank);

    group('Trio (Three of a Kind)', () {
      test('trip aces', () {
        final hand = [
          c(Suit.diamonds, Rank.ace),
          c(Suit.hearts, Rank.ace),
          c(Suit.spades, Rank.ace)
        ];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank3.trio);
        expect(result.mainCards.length, 3);
      });

      test('trip twos', () {
        final hand = [
          c(Suit.diamonds, Rank.two),
          c(Suit.hearts, Rank.two),
          c(Suit.spades, Rank.two)
        ];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank3.trio);
        expect(result.mainCards.first.rank, Rank.two);
      });
    });

    group('Pair', () {
      test('pair of aces with king kicker', () {
        final hand = [
          c(Suit.diamonds, Rank.ace),
          c(Suit.hearts, Rank.ace),
          c(Suit.spades, Rank.king)
        ];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank3.pair);
        expect(result.mainCards.length, 2);
        expect(result.kickers.length, 1);
        expect(result.kickers.first.rank, Rank.king);
      });

      test('pair of twos with ace kicker', () {
        final hand = [
          c(Suit.diamonds, Rank.two),
          c(Suit.hearts, Rank.two),
          c(Suit.spades, Rank.ace)
        ];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank3.pair);
        expect(result.mainCards.first.rank, Rank.two);
        expect(result.kickers.first.rank, Rank.ace);
      });
    });

    group('High Card', () {
      test('ace high', () {
        final hand = [
          c(Suit.diamonds, Rank.ace),
          c(Suit.hearts, Rank.queen),
          c(Suit.spades, Rank.seven)
        ];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank3.highCard);
        expect(result.mainCards.isEmpty, true);
        expect(result.kickers.length, 3);
        expect(result.kickers[0].rank, Rank.ace);
      });

      test('king high', () {
        final hand = [
          c(Suit.diamonds, Rank.king),
          c(Suit.hearts, Rank.jack),
          c(Suit.spades, Rank.nine)
        ];
        final result = evaluator.evaluate(hand);
        expect(result.rank, HandRank3.highCard);
        expect(result.kickers[0].rank, Rank.king);
      });
    });

    group('Invalid input', () {
      test('throws on not 3 cards', () {
        expect(() => evaluator.evaluate([]), throwsArgumentError);
        expect(
          () => evaluator.evaluate([c(Suit.diamonds, Rank.ace)]),
          throwsArgumentError,
        );
        expect(
          () => evaluator.evaluate([
            c(Suit.diamonds, Rank.ace),
            c(Suit.hearts, Rank.king),
            c(Suit.spades, Rank.queen),
            c(Suit.clubs, Rank.jack),
          ]),
          throwsArgumentError,
        );
      });
    });
  });
}