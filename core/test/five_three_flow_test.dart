import 'dart:math';

import 'package:test/test.dart';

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

void main() {
  group('turn order', () {
    test('the winner acts last next round (rules example: player 5 wins)',
        () {
      final e = FiveThreeEngine(
          variant: GameVariant.threeCards,
          config: const GameConfig(ante: 2),
          seed: 3);
      final g = idleState(
        players: [for (var i = 1; i <= 10; i++) 'p$i'],
        lastWinner: 'p5',
      );
      final r = e.startRound(g);
      expect(r.roundOrder, [
        'p6', 'p7', 'p8', 'p9', 'p10',
        'p1', 'p2', 'p3', 'p4', 'p5',
      ]);
      expect(r.roundOrder.first, 'p6'); // seat after the winner acts first
      expect(r.roundOrder.last, 'p5'); // the winner acts last
    });

    test('with no winner the order stays the same (default)', () {
      final e = FiveThreeEngine(
          variant: GameVariant.threeCards,
          config: const GameConfig(ante: 2),
          seed: 3);
      final g = idleState(
        players: const ['p1', 'p2', 'p3', 'p4'],
        turnOrder: const ['p3', 'p4', 'p1', 'p2'],
      );
      final r = e.startRound(g);
      expect(r.roundOrder, ['p3', 'p4', 'p1', 'p2']);
    });

    test('config can reset the order after a no-winner round', () {
      const cfg = GameConfig(ante: 2, keepOrderOnNoWinner: false);
      final e = FiveThreeEngine(
          variant: GameVariant.threeCards, config: cfg, seed: 3);
      final g = idleState(
        players: const ['p1', 'p2', 'p3', 'p4'],
        turnOrder: const ['p3', 'p4', 'p1', 'p2'],
        config: cfg,
      );
      final r = e.startRound(g);
      expect(r.roundOrder, ['p1', 'p2', 'p3', 'p4']); // back to seat order
    });
  });

  group('full game', () {
    for (final variant in [GameVariant.fiveCards, GameVariant.threeCards]) {
      test('$variant: money is conserved and the game replays exactly',
          () async {
        final ids = ['p1', 'p2', 'p3', 'p4'];
        final engine = FiveThreeEngine(
          variant: variant,
          config: const GameConfig(ante: 2),
          seed: 20240101,
        );
        var state = engine.newGame(playerIds: ids, initialStack: 200);
        const total = 800;
        final bots = [
          for (var i = 0; i < ids.length; i++)
            BotPlayer(ids[i], random: Random(1000 + i)),
        ];

        var rounds = 0;
        while (rounds < 100) {
          final withMoney = state.stacks.values.where((s) => s > 0).length;
          if (withMoney <= 1) break; // game over: one player holds it all
          if (!engine.canStartRound(state)) break;
          state = engine.startRound(state);
          rounds++;

          var guard = 0;
          while (state.bettingOpen) {
            expect(guard++, lessThan(1000), reason: 'round never ended');
            final actor = state.actorId!;
            final action = await bots[ids.indexOf(actor)].decide(
              engine.viewFor(state, actor),
              engine.legalActions(state),
            );
            state = engine.apply(state, action);
          }

          expect(state.totalMoney, total, reason: 'money after round $rounds');
          expect(
            state.stacks.values.every((s) => s >= 0),
            isTrue,
            reason: 'negative stack after round $rounds',
          );
        }

        expect(rounds, greaterThan(0));
        expect(state.actionLog, isNotEmpty);

        // Replay from seed + action log rebuilds the identical final state.
        final replayed = engine.replay(
          state.actionLog,
          playerIds: ids,
          initialStack: 200,
        );
        expect(replayed, state);
      });
    }
  });
}
