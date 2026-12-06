import 'package:test/test.dart';

import 'package:galsuu_core/cards.dart';
import 'package:galsuu_core/games.dart';
import 'package:galsuu_core/players.dart';

/// State between rounds (no cards dealt, nobody to act).
GameState idleState({
  required List<String> players,
  int pot = 0,
  Map<String, int>? stacks,
  List<String>? turnOrder,
  String? lastWinner,
  GameVariant variant = GameVariant.threeCards,
  GameConfig config = const GameConfig(ante: 2),
}) =>
    GameState(
      variant: variant,
      config: config,
      roundNumber: 1,
      seatOrder: players,
      turnOrder: turnOrder ?? players,
      roundOrder: players,
      pot: pot,
      stacks: stacks ?? {for (final p in players) p: 100},
      hands: const {},
      satOut: const {},
      folded: const {},
      bets: const {},
      allIn: const {},
      turnIndex: -1,
      bettingOpen: false,
      lastWinner: lastWinner,
      actionLog: const [],
    );

/// Mid-round state with given hands dealt and nobody acted yet.
GameState dealtState({
  required List<String> order,
  required int pot,
  required Map<String, int> stacks,
  required Map<String, List<Card>> hands,
  GameVariant variant = GameVariant.threeCards,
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
      turnIndex: 0,
      bettingOpen: true,
      lastWinner: null,
      actionLog: const [],
    );

FiveThreeEngine engine3({int seed = 42, GameConfig config = const GameConfig(ante: 2)}) =>
    FiveThreeEngine(
      variant: GameVariant.threeCards,
      config: config,
      seed: seed,
    );

void main() {
  group('newGame validation', () {
    final e5 = FiveThreeEngine(
        variant: GameVariant.fiveCards, config: const GameConfig(ante: 2));

    test('needs at least 2 players', () {
      expect(() => e5.newGame(playerIds: ['p1']), throwsArgumentError);
    });

    test('5 Cards allows 2 to 10 players', () {
      expect(
        () => e5.newGame(
            playerIds: List.generate(10, (i) => 'p$i')),
        returnsNormally,
      );
      expect(
        () => e5.newGame(
            playerIds: List.generate(11, (i) => 'p$i')),
        throwsArgumentError,
      );
    });

    test('3 Cards allows 2 to 17 players', () {
      final e3 = engine3();
      expect(
        () => e3.newGame(
            playerIds: List.generate(17, (i) => 'p$i')),
        returnsNormally,
      );
      expect(
        () => e3.newGame(
            playerIds: List.generate(18, (i) => 'p$i')),
        throwsArgumentError,
      );
    });

    test('rejects duplicate player ids', () {
      expect(
        () => e5.newGame(playerIds: ['a', 'b', 'a']),
        throwsArgumentError,
      );
    });
  });

  group('ante', () {
    test('collects antes when the pot is below the threshold', () {
      final e = engine3();
      final g = e.newGame(playerIds: ['a', 'b', 'c', 'd'], initialStack: 100);
      final r = e.startRound(g);
      // threshold: ante * players * multiplier = 2 * 4 * 2 = 16 > pot 0
      expect(r.pot, 8);
      expect(r.stacks['a'], 98);
      expect(r.bettingOpen, isTrue);
      expect(r.hands['a'], hasLength(3));
    });

    test('carries a big pot over without collecting antes', () {
      final e = engine3();
      final g = idleState(
        players: const ['a', 'b', 'c', 'd'],
        pot: 16, // exactly the threshold: 2 * 4 * 2
        stacks: const {'a': 100, 'b': 0, 'c': 100, 'd': 100},
      );
      final r = e.startRound(g);
      expect(r.pot, 16);
      expect(r.stacks['b'], 0); // nobody pays anything
      // No ante was due, so a broke player still gets cards.
      expect(r.roundOrder, contains('b'));
      expect(r.hands['b'], hasLength(3));
    });

    test('a player who cannot afford the ante sits out without cards', () {
      final e = engine3();
      final g = e.newGame(
        playerIds: ['a', 'b', 'c'],
        initialStacks: const {'a': 100, 'b': 1, 'c': 100},
      );
      final r = e.startRound(g);
      expect(r.satOut, contains('b'));
      expect(r.roundOrder, ['a', 'c']);
      expect(r.hands.containsKey('b'), isFalse);
      expect(r.pot, 4); // only a and c paid
      expect(r.stacks['a'], 98);
      expect(r.stacks['b'], 1);
      expect(r.stacks['c'], 98);
      expect(r.bettingOpen, isTrue);
    });

    test('round does not start when nobody can afford the ante', () {
      final e = engine3();
      final g = e.newGame(
        playerIds: ['a', 'b'],
        initialStacks: const {'a': 1, 'b': 1},
      );
      expect(e.canStartRound(g), isFalse);
      final r = e.startRound(g);
      expect(r, same(g)); // unchanged: callers treat this as game over
      expect(r.roundNumber, 0);
    });

    test('cannot start a second round while one is in progress', () {
      final e = engine3();
      final r = e.startRound(e.newGame(playerIds: ['a', 'b']));
      expect(() => e.startRound(r), throwsStateError);
    });
  });

  group('dealing', () {
    test('10-player 5 Cards deals 50 unique cards', () {
      final e = FiveThreeEngine(
          variant: GameVariant.fiveCards,
          config: const GameConfig(ante: 2),
          seed: 99);
      final r = e.startRound(
          e.newGame(playerIds: List.generate(10, (i) => 'p$i')));
      final all = [for (final h in r.hands.values) ...h];
      expect(all, hasLength(50));
      expect(all.toSet(), hasLength(50)); // one deck, no duplicates
      for (final h in r.hands.values) {
        expect(h, hasLength(5));
      }
    });

    test('17-player 3 Cards deals 51 unique cards', () {
      final e = engine3(seed: 99);
      final r = e.startRound(
          e.newGame(playerIds: List.generate(17, (i) => 'p$i')));
      final all = [for (final h in r.hands.values) ...h];
      expect(all, hasLength(51));
      expect(all.toSet(), hasLength(51));
      for (final h in r.hands.values) {
        expect(h, hasLength(3));
      }
    });

    test('same seed deals the same hands, a different seed usually differs',
        () {
      final a = engine3(seed: 7);
      final b = engine3(seed: 7);
      final c = engine3(seed: 8);
      final ids = ['a', 'b', 'c'];
      final ra = a.startRound(a.newGame(playerIds: ids));
      final rb = b.startRound(b.newGame(playerIds: ids));
      final rc = c.startRound(c.newGame(playerIds: ids));
      expect(ra.hands, rb.hands);
      expect(ra.hands == rc.hands, isFalse);
    });
  });

  group('legal actions and bet validation', () {
    test('5 Cards: a high-card hand may only fold', () {
      final e = FiveThreeEngine(
          variant: GameVariant.fiveCards,
          config: const GameConfig(ante: 2),
          seed: 1);
      final s = dealtState(
        variant: GameVariant.fiveCards,
        order: const ['a', 'b'],
        pot: 20,
        stacks: const {'a': 100, 'b': 100},
        hands: const {
          'a': [Card(Suit.spades, Rank.ace), Card(Suit.hearts, Rank.king), Card(Suit.clubs, Rank.queen), Card(Suit.diamonds, Rank.nine), Card(Suit.hearts, Rank.seven)],
          'b': [Card(Suit.spades, Rank.four), Card(Suit.hearts, Rank.four), Card(Suit.clubs, Rank.nine), Card(Suit.diamonds, Rank.two), Card(Suit.hearts, Rank.seven)],
        },
      );
      expect(e.legalActions(s), [const FoldAction()]);
      expect(() => e.apply(s, const BetAction(2)), throwsArgumentError);
    });

    test('5 Cards: a pair or better may bet', () {
      final e = FiveThreeEngine(
          variant: GameVariant.fiveCards,
          config: const GameConfig(ante: 2),
          seed: 1);
      final s = dealtState(
        variant: GameVariant.fiveCards,
        order: const ['a', 'b'],
        pot: 10,
        stacks: const {'a': 100, 'b': 100},
        hands: const {
          'a': [Card(Suit.spades, Rank.four), Card(Suit.hearts, Rank.four), Card(Suit.clubs, Rank.nine), Card(Suit.diamonds, Rank.two), Card(Suit.hearts, Rank.seven)],
          'b': [Card(Suit.spades, Rank.ace), Card(Suit.hearts, Rank.king), Card(Suit.clubs, Rank.queen), Card(Suit.diamonds, Rank.nine), Card(Suit.hearts, Rank.seven)],
        },
      );
      final bets = [
        for (final a in e.legalActions(s))
          if (a is BetAction) a.amount,
      ];
      expect(bets, const [2, 4, 6, 8, 10]);
    });

    test('3 Cards: any hand may bet, including high card', () {
      final e = engine3();
      final s = dealtState(
        order: const ['a', 'b'],
        pot: 6,
        stacks: const {'a': 100, 'b': 100},
        hands: const {
          'a': [Card(Suit.spades, Rank.ace), Card(Suit.hearts, Rank.king), Card(Suit.clubs, Rank.queen)],
          'b': [Card(Suit.spades, Rank.two), Card(Suit.hearts, Rank.three), Card(Suit.clubs, Rank.four)],
        },
      );
      final bets = [
        for (final a in e.legalActions(s))
          if (a is BetAction) a.amount,
      ];
      expect(bets, const [2, 4, 6]);
    });

    test('bets never exceed the stack', () {
      final e = engine3();
      final s = dealtState(
        order: const ['a', 'b'],
        pot: 20,
        stacks: const {'a': 15, 'b': 100},
        hands: const {
          'a': [Card(Suit.spades, Rank.ace), Card(Suit.hearts, Rank.king), Card(Suit.clubs, Rank.queen)],
          'b': [Card(Suit.spades, Rank.two), Card(Suit.hearts, Rank.three), Card(Suit.clubs, Rank.four)],
        },
      );
      final bets = [
        for (final a in e.legalActions(s))
          if (a is BetAction) a.amount,
      ];
      expect(bets, const [2, 4, 6, 8, 10, 12, 14]); // never more than 15
      expect(() => e.apply(s, const BetAction(16)), throwsArgumentError);
    });

    test('rejects a bet that is not a multiple of the ante', () {
      final e = engine3();
      final s = dealtState(
        order: const ['a', 'b'],
        pot: 20,
        stacks: const {'a': 100, 'b': 100},
        hands: const {
          'a': [Card(Suit.spades, Rank.ace), Card(Suit.hearts, Rank.king), Card(Suit.clubs, Rank.queen)],
          'b': [Card(Suit.spades, Rank.two), Card(Suit.hearts, Rank.three), Card(Suit.clubs, Rank.four)],
        },
      );
      expect(() => e.apply(s, const BetAction(3)), throwsArgumentError);
      expect(() => e.apply(s, const BetAction(22)), throwsArgumentError); // over pot
      expect(() => e.apply(s, const BetAction(0)), throwsArgumentError);
    });

    test('throws when no round is in progress', () {
      final e = engine3();
      final s = idleState(players: const ['a', 'b']);
      expect(() => e.apply(s, const FoldAction()), throwsStateError);
      expect(e.legalActions(s), isEmpty);
    });
  });

  group('showdown', () {
    test('only bettors are compared; folded hands do not win', () {
      final e = engine3();
      // a folds a trio, b bets a high card, c folds: only b is left betting.
      final s = dealtState(
        order: const ['a', 'b', 'c'],
        pot: 10,
        stacks: const {'a': 100, 'b': 100, 'c': 100},
        hands: const {
          'a': [Card(Suit.spades, Rank.ace), Card(Suit.hearts, Rank.ace), Card(Suit.clubs, Rank.ace)],
          'b': [Card(Suit.spades, Rank.two), Card(Suit.hearts, Rank.three), Card(Suit.clubs, Rank.four)],
          'c': [Card(Suit.spades, Rank.king), Card(Suit.hearts, Rank.queen), Card(Suit.clubs, Rank.jack)],
        },
      );
      final afterA = e.apply(s, const FoldAction());
      final afterB = e.apply(afterA, const BetAction(4));
      final afterC = e.apply(afterB, const FoldAction());
      expect(afterC.bettingOpen, isFalse);
      expect(afterC.lastWinner, 'b');
      expect(afterC.pot, 6); // 10 + 4 - 8 paid out
      expect(afterC.stacks['b'], 104); // 100 - 4 + 8
      expect(afterC.stacks['a'], 100); // folded trio never got compared
      expect(afterC.stacks['c'], 100);
      expect(afterC.totalMoney, 310);
    });

    test('the better hand wins when two players bet', () {
      final e = engine3();
      final s = dealtState(
        order: const ['a', 'b'],
        pot: 10,
        stacks: const {'a': 100, 'b': 100},
        hands: const {
          'a': [Card(Suit.spades, Rank.ace), Card(Suit.hearts, Rank.ace), Card(Suit.clubs, Rank.king)],
          // High card only: mixed suits, no flush, no straight.
          'b': [Card(Suit.diamonds, Rank.king), Card(Suit.hearts, Rank.nine), Card(Suit.clubs, Rank.four)],
        },
      );
      final afterA = e.apply(s, const BetAction(6));
      final afterB = e.apply(afterA, const BetAction(10)); // pot grew to 16
      expect(afterB.lastWinner, 'a'); // pair of aces beats a high card
      expect(afterB.pot, 14); // 10 + 6 + 10 - 12 paid out
      expect(afterB.stacks['a'], 106); // 100 - 6 + 12
      expect(afterB.stacks['b'], 90); // 100 - 10
      expect(afterB.totalMoney, 210);
    });
  });

  group('nobody-bet rule', () {
    test('3 Cards: the last bettor wins the whole pot automatically', () {
      final e = engine3();
      final s = dealtState(
        order: const ['a', 'b'],
        pot: 30,
        stacks: const {'a': 100, 'b': 100},
        hands: const {
          'a': [Card(Suit.spades, Rank.ace), Card(Suit.hearts, Rank.king), Card(Suit.clubs, Rank.queen)],
          'b': [Card(Suit.spades, Rank.two), Card(Suit.hearts, Rank.three), Card(Suit.clubs, Rank.four)],
        },
      );
      final afterFold = e.apply(s, const FoldAction());
      expect(afterFold.bettingOpen, isFalse);
      expect(afterFold.lastWinner, 'b'); // high card is enough in 3 Cards
      expect(afterFold.pot, 0);
      expect(afterFold.stacks['b'], 130);
    });

    test('a lone active player auto-resolves his own round', () {
      final e = engine3();
      final g = e.newGame(
        playerIds: ['a', 'b', 'c'],
        initialStacks: const {'a': 100, 'b': 1, 'c': 1},
      );
      // b and c cannot afford the ante, so a is the only actor.
      final r = e.startRound(g);
      expect(r.bettingOpen, isFalse);
      expect(r.lastWinner, 'a');
      expect(r.pot, 0); // whole pot back to a
      expect(r.stacks['a'], 100); // his own ante returned, nothing gained
      expect(r.stacks['b'], 1);
    });
  });

  group('player view', () {
    test('shows own cards, pot, stacks, and turn order only', () {
      final e = engine3(seed: 5);
      final r = e.startRound(e.newGame(playerIds: ['a', 'b', 'c']));
      final viewA = e.viewFor(r, 'a');
      final viewB = e.viewFor(r, 'b');

      expect(viewA.holeCards, r.hands['a']);
      expect(viewB.holeCards, r.hands['b']);
      expect(viewA.holeCards == r.hands['b'], isFalse);
      expect(viewA.pot, r.pot);
      expect(viewA.allStacks, r.stacks);
      expect(viewA.seatOrder, r.roundOrder);
      expect(viewA.currentTurnIndex, 0);
      expect(viewA.isMyTurn, isTrue);
      expect(viewB.isMyTurn, isFalse);
      expect(viewA.publicCards, isEmpty); // 5/3 Cards has no public cards
      expect(viewA.actionHistory, isEmpty);
    });

    test('records every action in history for both seats', () {
      final e = engine3();
      final r = e.startRound(e.newGame(playerIds: ['a', 'b', 'c']));
      final afterFold = e.apply(r, const FoldAction());
      final viewB = e.viewFor(afterFold, 'b');
      expect(viewB.actionHistory, hasLength(1));
      expect(viewB.actionHistory.single.playerId, 'a');
      expect(viewB.actionHistory.single.action, isA<FoldAction>());
      expect(viewB.isMyTurn, isTrue);
    });
  });
}
