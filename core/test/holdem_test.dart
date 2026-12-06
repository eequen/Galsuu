import 'package:test/test.dart';

import 'package:galsuu_core/cards.dart';
import 'package:galsuu_core/evaluators.dart';
import 'package:galsuu_core/games.dart';

void main() {
  Card c(Suit suit, Rank rank) => Card(suit, rank);

  group('Holdem best five', () {
    test('takes the best five from seven cards', () {
      final cards = [
        c(Suit.diamonds, Rank.ace),
        c(Suit.hearts, Rank.ace),
        c(Suit.spades, Rank.ace),
        c(Suit.clubs, Rank.king),
        c(Suit.diamonds, Rank.king),
        c(Suit.hearts, Rank.two),
        c(Suit.spades, Rank.five),
      ];
      final result = HoldemEvaluator.evaluate(cards);
      expect(result.rank, HandRank5.fullHouse);
    });

    test('compares kickers for two pair', () {
      final a = HoldemEvaluator.evaluate([
        c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace),
        c(Suit.spades, Rank.king), c(Suit.clubs, Rank.king),
        c(Suit.diamonds, Rank.queen), c(Suit.hearts, Rank.five),
        c(Suit.clubs, Rank.two),
      ]);
      final b = HoldemEvaluator.evaluate([
        c(Suit.diamonds, Rank.ace), c(Suit.hearts, Rank.ace),
        c(Suit.spades, Rank.king), c(Suit.clubs, Rank.king),
        c(Suit.diamonds, Rank.jack), c(Suit.hearts, Rank.five),
        c(Suit.clubs, Rank.two),
      ]);
      expect(compareHand5(a, b) > 0, isTrue);
    });
  });

  group('Holdem side pots', () {
    test('creates main and side pots for uneven all-ins', () {
      final pots = HoldemSidePot.calculate({
        'a': 25,
        'b': 50,
        'c': 100,
      }, eligibleByContribution: {
        'a': const {'a', 'b', 'c'},
        'b': const {'b', 'c'},
        'c': const {'c'},
      });
      expect(pots.map((p) => p.amount), [75, 50, 50]);
      expect(pots[0].eligible, unorderedEquals({'a', 'b', 'c'}));
      expect(pots[2].eligible, unorderedEquals({'c'}));
    });

    test('all-in for less than a call is still a valid partial pot', () {
      final pots = HoldemSidePot.calculate({
        'a': 10,
        'b': 30,
      }, eligibleByContribution: {
        'a': const {'a', 'b'},
        'b': const {'b'},
      });
      expect(pots.map((p) => p.amount), [20, 20]);
    });
  });

  group('Holdem hand state', () {
    test('heads-up dealer posts small blind and acts first pre-flop', () {
      final engine = HoldemEngine(
        playerIds: const ['a', 'b'],
        initialStacks: const {'a': 100, 'b': 100},
        config: const HoldemConfig(smallBlind: 5, bigBlind: 10),
        seed: 7,
      );
      final state = engine.newHand();
      expect(state.dealerIndex, 0);
      expect(state.smallBlindIndex, 0);
      expect(state.bigBlindIndex, 1);
      expect(state.actorIndex, 0);
      expect(state.contributions['a'], 5);
      expect(state.contributions['b'], 10);
    });

    test('button rotates after each hand', () {
      final engine = HoldemEngine(
        playerIds: const ['a', 'b', 'c'],
        initialStacks: const {'a': 100, 'b': 100, 'c': 100},
        config: const HoldemConfig(smallBlind: 5, bigBlind: 10),
        seed: 11,
      );
      final first = engine.newHand();
      final second = engine.newHand(first);
      expect(second.dealerIndex, 1);
      expect(second.smallBlindIndex, 2);
      expect(second.bigBlindIndex, 0);
    });
  });
}
