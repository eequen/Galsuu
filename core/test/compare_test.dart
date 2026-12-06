import 'package:test/test.dart';

import 'package:galsuu_core/cards.dart';
import 'package:galsuu_core/evaluators.dart';

void main() {
  group('Hand Comparison', () {
    final evaluator5 = Evaluator5();
    final evaluator3 = Evaluator3();

    // Helper to create cards easily
    Card c(Suit suit, Rank rank) => Card(suit, rank);

    group('compareHand5', () {
      test('straight flush beats quads', () {
        final sf = evaluator5.evaluate([c(Suit.diamonds, Rank.nine), c(Suit.diamonds, Rank.eight), c(Suit.diamonds, Rank.seven), c(Suit.diamonds, Rank.six), c(Suit.diamonds, Rank.five)]);
        final quads = evaluator5.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.ace), c(Suit.clubs, Rank.ace), c(Suit.diamonds, Rank.king)]);
        expect(compareHand5(sf, quads), greaterThan(0));
      });

      test('quads beat full house', () {
        final quads = evaluator5.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.ace), c(Suit.clubs, Rank.ace), c(Suit.diamonds, Rank.king)]);
        final fh = evaluator5.evaluate([c(Suit.diamonds, Rank.king), c(Suit.hearts, Rank.king), c(Suit.spades, Rank.king), c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace)]);
        expect(compareHand5(quads, fh), greaterThan(0));
      });

      test('full house beats flush', () {
        final fh = evaluator5.evaluate([c(Suit.diamonds, Rank.king), c(Suit.hearts, Rank.king), c(Suit.spades, Rank.king), c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace)]);
        final flush = evaluator5.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.diamonds, Rank.queen), c(Suit.diamonds, Rank.ten), c(Suit.diamonds, Rank.seven), c(Suit.diamonds, Rank.two)]);
        expect(compareHand5(fh, flush), greaterThan(0));
      });

      test('flush beats straight', () {
        final flush = evaluator5.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.diamonds, Rank.queen), c(Suit.diamonds, Rank.ten), c(Suit.diamonds, Rank.seven), c(Suit.diamonds, Rank.two)]);
        final straight = evaluator5.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.king), c(Suit.spades, Rank.queen), c(Suit.clubs, Rank.jack), c(Suit.diamonds, Rank.ten)]);
        expect(compareHand5(flush, straight), greaterThan(0));
      });

      test('straight beats trio', () {
        final straight = evaluator5.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.king), c(Suit.spades, Rank.queen), c(Suit.clubs, Rank.jack), c(Suit.diamonds, Rank.ten)]);
        final trio = evaluator5.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.ace), c(Suit.diamonds, Rank.king), c(Suit.hearts, Rank.queen)]);
        expect(compareHand5(straight, trio), greaterThan(0));
      });

      test('trio beats two pair', () {
        final trio = evaluator5.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.ace), c(Suit.diamonds, Rank.king), c(Suit.hearts, Rank.queen)]);
        final twoPair = evaluator5.evaluate([c(Suit.diamonds, Rank.king), c(Suit.hearts, Rank.king), c(Suit.spades, Rank.queen), c(Suit.clubs, Rank.queen), c(Suit.diamonds, Rank.ace)]);
        expect(compareHand5(trio, twoPair), greaterThan(0));
      });

      test('two pair beats pair', () {
        final twoPair = evaluator5.evaluate([c(Suit.diamonds, Rank.king), c(Suit.hearts, Rank.king), c(Suit.spades, Rank.queen), c(Suit.clubs, Rank.queen), c(Suit.diamonds, Rank.ace)]);
        final pair = evaluator5.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.king), c(Suit.clubs, Rank.queen), c(Suit.diamonds, Rank.jack)]);
        expect(compareHand5(twoPair, pair), greaterThan(0));
      });

      test('pair beats high card', () {
        final pair = evaluator5.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.king), c(Suit.clubs, Rank.queen), c(Suit.diamonds, Rank.jack)]);
        final highCard = evaluator5.evaluate([c(Suit.diamonds, Rank.king), c(Suit.hearts, Rank.queen), c(Suit.spades, Rank.ten), c(Suit.clubs, Rank.seven), c(Suit.diamonds, Rank.three)]); // K-Q-10-7-3, no straight
        expect(compareHand5(pair, highCard), greaterThan(0));
      });

      test('higher pair beats lower pair', () {
        final pairAces = evaluator5.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.king), c(Suit.clubs, Rank.queen), c(Suit.diamonds, Rank.jack)]);
        final pairKings = evaluator5.evaluate([c(Suit.diamonds, Rank.king), c(Suit.hearts, Rank.king), c(Suit.spades, Rank.ace), c(Suit.clubs, Rank.queen), c(Suit.diamonds, Rank.jack)]);
        expect(compareHand5(pairAces, pairKings), greaterThan(0));
      });

      test('same pair, higher kicker wins', () {
        final pairAcesKQ = evaluator5.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.king), c(Suit.clubs, Rank.queen), c(Suit.diamonds, Rank.jack)]);
        final pairAcesKJ = evaluator5.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.king), c(Suit.clubs, Rank.jack), c(Suit.diamonds, Rank.ten)]);
        expect(compareHand5(pairAcesKQ, pairAcesKJ), greaterThan(0));
      });

      test('same hand, suit tiebreak', () {
        // Same ranks, different suits - highest suit wins
        final hand1 = evaluator5.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.king), c(Suit.spades, Rank.queen), c(Suit.clubs, Rank.jack), c(Suit.diamonds, Rank.ten)]);
        final hand2 = evaluator5.evaluate([c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.king), c(Suit.clubs, Rank.queen), c(Suit.diamonds, Rank.jack), c(Suit.hearts, Rank.ten)]);
        // hand1 has A♦ (highest suit), hand2 has A♥
        expect(compareHand5(hand1, hand2), greaterThan(0));
      });

      test('ace-low straight (wheel) is lowest straight', () {
        final wheel = evaluator5.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.five), c(Suit.spades, Rank.four), c(Suit.clubs, Rank.three), c(Suit.diamonds, Rank.two)]);
        final sixHigh = evaluator5.evaluate([c(Suit.diamonds, Rank.six), c(Suit.hearts, Rank.five), c(Suit.spades, Rank.four), c(Suit.clubs, Rank.three), c(Suit.diamonds, Rank.two)]);
        expect(compareHand5(sixHigh, wheel), greaterThan(0));
      });
    });

    group('compareHand3', () {
      test('straight flush beats trio', () {
        final sf = evaluator3.evaluate([c(Suit.diamonds, Rank.five), c(Suit.diamonds, Rank.four), c(Suit.diamonds, Rank.three)]);
        final trio = evaluator3.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.ace)]);
        expect(compareHand3(sf, trio), greaterThan(0));
      });

      test('trio beats straight', () {
        final trio = evaluator3.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.ace)]);
        final straight = evaluator3.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.king), c(Suit.spades, Rank.queen)]);
        expect(compareHand3(trio, straight), greaterThan(0));
      });

      test('straight beats flush (standard 3-card order)', () {
        final straight = evaluator3.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.king), c(Suit.spades, Rank.queen)]);
        final flush = evaluator3.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.diamonds, Rank.queen), c(Suit.diamonds, Rank.seven)]);
        expect(compareHand3(straight, flush), greaterThan(0));
      });

      test('flush beats pair', () {
        final flush = evaluator3.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.diamonds, Rank.queen), c(Suit.diamonds, Rank.seven)]);
        final pair = evaluator3.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.king)]);
        expect(compareHand3(flush, pair), greaterThan(0));
      });

      test('pair beats high card', () {
        final pair = evaluator3.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.king)]);
        final highCard = evaluator3.evaluate([c(Suit.diamonds, Rank.king), c(Suit.hearts, Rank.queen), c(Suit.spades, Rank.nine)]); // K-Q-9, no straight
        expect(compareHand3(pair, highCard), greaterThan(0));
      });

      test('higher straight beats lower straight', () {
        final akq = evaluator3.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.king), c(Suit.spades, Rank.queen)]);
        final kqj = evaluator3.evaluate([c(Suit.diamonds, Rank.king), c(Suit.hearts, Rank.queen), c(Suit.spades, Rank.jack)]);
        expect(compareHand3(akq, kqj), greaterThan(0));
      });

      test('ace-low straight (3-high) is lowest straight', () {
        final wheel = evaluator3.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.three), c(Suit.spades, Rank.two)]);
        final fourHigh = evaluator3.evaluate([c(Suit.diamonds, Rank.four), c(Suit.hearts, Rank.three), c(Suit.spades, Rank.two)]);
        expect(compareHand3(fourHigh, wheel), greaterThan(0));
      });

      test('same hand, suit tiebreak', () {
        final hand1 = evaluator3.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.king), c(Suit.spades, Rank.queen)]);
        final hand2 = evaluator3.evaluate([c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.king), c(Suit.clubs, Rank.queen)]);
        expect(compareHand3(hand1, hand2), greaterThan(0));
      });
    });

    group('findBestHand5', () {
      test('finds best among multiple hands', () {
        final hands = [
          evaluator5.evaluate([c(Suit.diamonds, Rank.king), c(Suit.hearts, Rank.king), c(Suit.spades, Rank.queen), c(Suit.clubs, Rank.queen), c(Suit.diamonds, Rank.ace)]), // two pair
          evaluator5.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.ace), c(Suit.diamonds, Rank.king), c(Suit.hearts, Rank.queen)]), // trips
          evaluator5.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.king), c(Suit.spades, Rank.queen), c(Suit.clubs, Rank.jack), c(Suit.diamonds, Rank.ten)]), // straight
        ];
        expect(findBestHand5(hands), 2); // straight wins
      });

      test('throws on empty list', () {
        expect(() => findBestHand5([]), throwsArgumentError);
      });
    });

    group('findBestHand3', () {
      test('finds best among multiple hands', () {
        final hands = [
          evaluator3.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace), c(Suit.spades, Rank.king)]), // pair
          evaluator3.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.king), c(Suit.spades, Rank.queen)]), // straight
          evaluator3.evaluate([c(Suit.diamonds, Rank.ace), c(Suit.diamonds, Rank.queen), c(Suit.diamonds, Rank.seven)]), // flush
        ];
        expect(findBestHand3(hands), 1); // straight wins (above flush in 3-card order)
      });

      test('throws on empty list', () {
        expect(() => findBestHand3([]), throwsArgumentError);
      });
    });
  });
}