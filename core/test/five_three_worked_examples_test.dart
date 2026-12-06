import 'package:test/test.dart';

import 'package:galsuu_core/cards.dart';
import 'package:galsuu_core/games.dart';
import 'package:galsuu_core/players.dart';

/// Builds a mid-round state directly so the worked examples can set up an
/// exact pot, hands, and turn without going through the ante and deal.
GameState bettingState({
  required GameVariant variant,
  required List<String> order,
  required int pot,
  required Map<String, int> stacks,
  required Map<String, List<Card>> hands,
  int turnIndex = 0,
  GameConfig config = const GameConfig(ante: 2),
}) =>
    GameState(
      variant: variant,
      config: config,
      roundNumber: 1,
      seatOrder: order,
      turnOrder: order,
      roundOrder: order,
      pot: pot,
      stacks: stacks,
      hands: hands,
      satOut: const {},
      folded: const {},
      bets: const {},
      allIn: const {},
      turnIndex: turnIndex,
      bettingOpen: true,
      lastWinner: null,
      actionLog: const [],
    );

Card c(Suit suit, Rank rank) => Card(suit, rank);

void main() {
  final engine = FiveThreeEngine(
    variant: GameVariant.threeCards,
    config: const GameConfig(ante: 2),
    seed: 42,
  );

  group('Worked example 1 (pot 20, Juan wins)', () {
    // Pot 20, ante 2. Juan bets 20, pot 40. Pedro bets 10, pot 50.
    // Juan wins: he takes his 20 back plus 20 from the pot. Pot left: 10.
    test('Juan takes 40 out of a pot of 50, leaving 10', () {
      final state = bettingState(
        variant: GameVariant.threeCards,
        order: const ['Juan', 'Pedro'],
        pot: 20,
        stacks: const {'Juan': 100, 'Pedro': 100},
        hands: const {
          'Juan': [Card(Suit.spades, Rank.ace), Card(Suit.hearts, Rank.ace), Card(Suit.clubs, Rank.two)],
          'Pedro': [Card(Suit.diamonds, Rank.king), Card(Suit.diamonds, Rank.queen), Card(Suit.clubs, Rank.nine)],
        },
      );

      final afterJuan = engine.apply(state, const BetAction(20));
      expect(afterJuan.pot, 40);
      expect(afterJuan.stacks['Juan'], 80);

      final afterPedro = engine.apply(afterJuan, const BetAction(10));
      // Pedro is the last actor, so the showdown resolves inside this
      // transition: the pot briefly reaches 50 and is paid out at once.
      expect(afterPedro.bettingOpen, isFalse);
      expect(afterPedro.lastWinner, 'Juan');
      expect(afterPedro.pot, 10); // 50 - 20 back - 20 from the pot
      expect(afterPedro.stacks['Juan'], 120); // 100 - 20 + 40
      expect(afterPedro.stacks['Pedro'], 90); // 100 - 10
      expect(afterPedro.totalMoney, 220); // money is conserved
    });
  });

  group('Worked example 2 (pot 20, player 2 wins all)', () {
    // Pot 20. Player 1 bets 20 (pot 40). Player 2 bets 40 (pot 80).
    // Player 2 wins: 40 back plus 40. Pot resets to 0 and everyone antes
    // next round.
    test('Winner takes the whole pot, then everyone antes next round', () {
      final state = bettingState(
        variant: GameVariant.threeCards,
        order: const ['p1', 'p2'],
        pot: 20,
        stacks: const {'p1': 100, 'p2': 100},
        hands: const {
          'p1': [Card(Suit.spades, Rank.king), Card(Suit.hearts, Rank.jack), Card(Suit.clubs, Rank.seven)],
          'p2': [Card(Suit.diamonds, Rank.nine), Card(Suit.hearts, Rank.nine), Card(Suit.clubs, Rank.three)],
        },
      );

      final afterP1 = engine.apply(state, const BetAction(20));
      expect(afterP1.pot, 40);

      final afterP2 = engine.apply(afterP1, const BetAction(40));
      // P2 is the last actor: the pot briefly reaches 80 and the showdown
      // pays out inside the same transition.
      expect(afterP2.bettingOpen, isFalse);
      expect(afterP2.lastWinner, 'p2');
      expect(afterP2.pot, 0); // 80 - 40 back - 40 from the pot
      expect(afterP2.stacks['p2'], 140); // 100 - 40 + 80
      expect(afterP2.stacks['p1'], 80); // 100 - 20
      expect(afterP2.totalMoney, 220);

      // Everyone antes next round: pot 0 is below ante * players * 2 = 8.
      final nextRound = engine.startRound(afterP2);
      expect(nextRound.pot, 4); // two antes of 2
      expect(nextRound.stacks['p1'], 78);
      expect(nextRound.stacks['p2'], 138);
      expect(nextRound.bettingOpen, isTrue);
      expect(nextRound.hands['p1'], hasLength(3));
      expect(nextRound.hands['p2'], hasLength(3));
    });
  });

  group('Worked example 3 (legal bets)', () {
    test('ante 2, pot 20: bets are 2, 4, 6 ... 20; 22 is illegal', () {
      final state = bettingState(
        variant: GameVariant.threeCards,
        order: const ['p1', 'p2'],
        pot: 20,
        stacks: const {'p1': 500, 'p2': 500},
        hands: const {
          'p1': [Card(Suit.spades, Rank.ace), Card(Suit.hearts, Rank.king), Card(Suit.clubs, Rank.queen)],
          'p2': [Card(Suit.diamonds, Rank.two), Card(Suit.hearts, Rank.three), Card(Suit.clubs, Rank.four)],
        },
      );

      final legal = engine.legalActions(state);
      final bets = [
        for (final a in legal)
          if (a is BetAction) a.amount,
      ];
      expect(bets, [for (var b = 2; b <= 20; b += 2) b]);
      expect(legal.first, isA<FoldAction>());

      expect(() => engine.apply(state, const BetAction(22)),
          throwsA(isA<ArgumentError>()));
    });

    test('ante 3, pot 20: bets are 3, 6, 9 ... up to the pot', () {
      final engine3 = FiveThreeEngine(
        variant: GameVariant.threeCards,
        config: const GameConfig(ante: 3),
        seed: 42,
      );
      final state = bettingState(
        variant: GameVariant.threeCards,
        order: const ['p1', 'p2'],
        pot: 20,
        stacks: const {'p1': 500, 'p2': 500},
        hands: const {
          'p1': [Card(Suit.spades, Rank.ace), Card(Suit.hearts, Rank.king), Card(Suit.clubs, Rank.queen)],
          'p2': [Card(Suit.diamonds, Rank.two), Card(Suit.hearts, Rank.three), Card(Suit.clubs, Rank.four)],
        },
        config: const GameConfig(ante: 3),
      );

      final bets = [
        for (final a in engine3.legalActions(state))
          if (a is BetAction) a.amount,
      ];
      expect(bets, const [3, 6, 9, 12, 15, 18]); // 21 would exceed pot 20
      expect(bets, isNot(contains(21)));
    });
  });

  group('Worked example 4 (nobody bet, last bettor holds a pair)', () {
    // 5 Cards, last bettor holds a pair and nobody bet: he wins the whole pot.
    test('last bettor wins the whole pot with a pair', () {
      final engine5 = FiveThreeEngine(
        variant: GameVariant.fiveCards,
        config: const GameConfig(ante: 2),
        seed: 7,
      );
      final state = bettingState(
        variant: GameVariant.fiveCards,
        order: const ['p1', 'p2'],
        pot: 30,
        stacks: const {'p1': 100, 'p2': 100},
        hands: const {
          // p1 auto-folds: high card only.
          'p1': [Card(Suit.spades, Rank.ace), Card(Suit.hearts, Rank.king), Card(Suit.clubs, Rank.queen), Card(Suit.diamonds, Rank.nine), Card(Suit.hearts, Rank.seven)],
          // p2 has a pair and is last to act.
          'p2': [Card(Suit.spades, Rank.four), Card(Suit.hearts, Rank.four), Card(Suit.clubs, Rank.nine), Card(Suit.diamonds, Rank.two), Card(Suit.hearts, Rank.seven)],
        },
      );

      // p1's only legal action is fold (high card auto-folds).
      expect(engine5.legalActions(state), [const FoldAction()]);

      final afterFold = engine5.apply(state, const FoldAction());
      expect(afterFold.bettingOpen, isFalse);
      expect(afterFold.lastWinner, 'p2');
      expect(afterFold.pot, 0); // whole pot
      expect(afterFold.stacks['p2'], 130); // 100 + 30
      expect(afterFold.stacks['p1'], 100);
      expect(afterFold.totalMoney, 230);
    });

    test('last bettor with only a high card ends with no winner', () {
      final engine5 = FiveThreeEngine(
        variant: GameVariant.fiveCards,
        config: const GameConfig(ante: 2),
        seed: 7,
      );
      final state = bettingState(
        variant: GameVariant.fiveCards,
        order: const ['p1', 'p2'],
        pot: 30,
        stacks: const {'p1': 100, 'p2': 100},
        hands: const {
          'p1': [Card(Suit.spades, Rank.ace), Card(Suit.hearts, Rank.king), Card(Suit.clubs, Rank.queen), Card(Suit.diamonds, Rank.nine), Card(Suit.hearts, Rank.seven)],
          'p2': [Card(Suit.spades, Rank.queen), Card(Suit.hearts, Rank.jack), Card(Suit.clubs, Rank.nine), Card(Suit.diamonds, Rank.six), Card(Suit.hearts, Rank.three)],
        },
      );

      final afterFold = engine5.apply(state, const FoldAction());
      expect(afterFold.bettingOpen, isFalse);
      expect(afterFold.lastWinner, isNull);
      expect(afterFold.pot, 30); // pot carries over
      expect(afterFold.stacks['p1'], 100);
      expect(afterFold.stacks['p2'], 100);
    });
  });
}
