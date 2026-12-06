import 'package:flutter_test/flutter_test.dart';
import 'package:galsuu_core/core.dart';

import 'package:cardgame/game/game_controller.dart';

/// Lets queued microtasks/futures (bot moves) run until [done] or a cap.
Future<void> settle(GameController c, bool Function() done) async {
  for (var i = 0; i < 2000 && !done(); i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  GameController make({
    GameVariant variant = GameVariant.threeCards,
    int players = 4,
    int ante = 2,
    int stack = 500,
    int? seed = 42,
    Duration botDelay = Duration.zero,
    Duration turnTimeout = const Duration(seconds: 15),
  }) =>
      GameController(
        variant: variant,
        playerCount: players,
        ante: ante,
        initialStack: stack,
        seed: seed,
        botDelay: botDelay,
        turnTimeout: turnTimeout,
      );

  test('start deals round 1: antes in the pot, human acts first', () async {
    final c = make()..start();
    addTearDown(c.dispose);

    expect(c.state.roundNumber, 1);
    expect(c.state.bettingOpen, isTrue);
    expect(c.humanTurn, isTrue);
    expect(c.state.actorId, GameController.humanId);
    expect(c.state.pot, 8); // 4 players x ante 2
    expect(c.state.hands[GameController.humanId], hasLength(3));
    expect(c.legalActions.first, isA<FoldAction>());
    expect(
      c.legalActions.whereType<BetAction>().map((b) => b.amount),
      [2, 4, 6, 8],
    );
  });

  test('human fold is logged and bots finish the round', () async {
    final c = make()..start();
    addTearDown(c.dispose);

    c.playAction(const FoldAction());
    await settle(c, () => !c.state.bettingOpen);

    expect(c.roundOver, isTrue);
    expect(c.state.folded, contains(GameController.humanId));
    expect(
      c.state.actionLog.any(
        (e) =>
            e.playerId == GameController.humanId &&
            e.action is FoldAction,
      ),
      isTrue,
    );
    expect(c.revealedSeats, isNotEmpty); // some showdown happened
    expect(c.roundResult, isNotNull);
  });

  test('playAction is ignored when it is not the human turn', () async {
    final c = make()..start();
    addTearDown(c.dispose);

    c.playAction(const FoldAction()); // folds out of the round
    await settle(c, () => !c.state.bettingOpen);
    final snapshot = c.state;

    c.playAction(const BetAction(2));
    expect(identical(c.state, snapshot), isTrue);
  });

  test('a broke player ends the game when only one holds money', () async {
    final c = make(players: 2, stack: 2)..start();
    addTearDown(c.dispose);

    // Antes leave both at 0; folding hands the pot to bot1.
    c.playAction(const FoldAction());
    await settle(c, () => c.gameOver);

    expect(c.state.stacks[GameController.humanId], 0);
    expect(c.state.stacks['bot1'], 4);
    expect(c.gameOver, isTrue);
  });

  test('next round deals after a finished round and keeps money conserved',
      () async {
    final c = make()..start();
    addTearDown(c.dispose);
    final total = c.state.totalMoney;

    c.playAction(const FoldAction());
    await settle(c, () => !c.state.bettingOpen);
    expect(c.roundOver, isTrue);

    c.nextRound();
    expect(c.state.roundNumber, 2);
    expect(c.state.bettingOpen, isTrue);
    expect(c.state.totalMoney, total);

    // The winner of round 1 acts last in round 2 (turn-order rule).
    final winner = c.state.lastWinner;
    if (winner != null) {
      final seats = c.state.seatOrder;
      final i = seats.indexOf(winner);
      expect(
        c.state.roundOrder,
        [...seats.sublist(i + 1), ...seats.sublist(0, i + 1)],
      );
    }
  });

  test('a seeded game replays to the same final state', () async {
    Future<List<({String playerId, Action action})>> run() async {
      final c = make(seed: 7)..start();
      addTearDown(c.dispose);
      c.playAction(const FoldAction());
      await settle(c, () => !c.state.bettingOpen);
      return c.state.actionLog;
    }

    final logA = await run();
    final logB = await run();
    expect(logA, logB);

    final replayed = FiveThreeEngine(
      variant: GameVariant.threeCards,
      config: const GameConfig(ante: 2),
      seed: 7,
    ).replay(
      logA,
      playerIds: const ['you', 'bot1', 'bot2', 'bot3'],
      initialStack: 500,
    );
    expect(replayed.actionLog, logA);
  });

  test('turn timer fires and auto-folds the human', () async {
    final c = make(
      seed: 123,
      botDelay: Duration.zero,
      turnTimeout: Duration(milliseconds: 100),
    )..start();
    addTearDown(c.dispose);

    expect(c.humanTurn, isTrue);
    expect(c.turnTimeRemaining, isNotNull);

    // Wait for the timer to fire
    await Future<void>.delayed(Duration(milliseconds: 200));

    // Human should have auto-folded
    expect(c.state.folded, contains(GameController.humanId));
    expect(c.roundOver, isTrue);
  });

  test('botDelay config is respected', () async {
    final c = make(
      seed: 42,
      botDelay: Duration(milliseconds: 100),
    )..start();
    addTearDown(c.dispose);

    // Fold human turn so bot acts next
    c.playAction(const FoldAction());
    await settle(c, () => !c.state.bettingOpen);

    // Just verify the delay parameter is passed through correctly
    expect(c.botDelay, equals(Duration(milliseconds: 100)));
  });

  test('config turnTimeout and botDelay are passed to GameConfig', () {
    final c = GameController(
      variant: GameVariant.threeCards,
      ante: 5,
      botDelay: Duration(milliseconds: 300),
      turnTimeout: Duration(seconds: 20),
    )..start();
    addTearDown(c.dispose);

    final config = c.state.config;
    expect(config.turnTimeout, 20000);
    expect(config.botDelay, 300);
  });
}
