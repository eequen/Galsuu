import 'dart:math';

import '../games.dart';
import '../players.dart';

class BotGameResult {
  final int rounds;
  final Map<String, int> finalStacks;
  final int illegalActions;

  const BotGameResult({
    required this.rounds,
    required this.finalStacks,
    required this.illegalActions,
  });
}

class BotHarness {
  static Future<BotGameResult> runFiveThree({
    required GameVariant variant,
    int gameCount = 1,
    int seed = 1,
  }) async {
    final ids = const ['easy', 'normal', 'hard', 'bluffer'];
    final engine = FiveThreeEngine(
      variant: variant,
      config: const GameConfig(ante: 2),
      seed: seed,
    );
    var state = engine.newGame(playerIds: ids, initialStack: 500);
    final bots = <String, Player>{
      'easy': FiveThreeBot(
        'easy',
        variant: variant,
        difficulty: BotDifficulty.easy,
        random: Random(seed),
      ),
      'normal': FiveThreeBot(
        'normal',
        variant: variant,
        difficulty: BotDifficulty.normal,
        random: Random(seed + 1),
      ),
      'hard': FiveThreeBot(
        'hard',
        variant: variant,
        difficulty: BotDifficulty.hard,
        random: Random(seed + 2),
      ),
      'bluffer': FiveThreeBot(
        'bluffer',
        variant: variant,
        personality: BotPersonality.bluffer,
        random: Random(seed + 3),
      ),
    };
    var rounds = 0;
    var illegalActions = 0;
    for (var game = 0; game < gameCount; game++) {
      while (rounds < gameCount * 40) {
        if (state.stacks.values.where((stack) => stack > 0).length <= 1) break;
        if (!engine.canStartRound(state)) break;
        state = engine.startRound(state);
        rounds++;

        var guard = 0;
        while (state.bettingOpen) {
          if (guard++ > 100) {
            illegalActions++;
            break;
          }
          final actor = state.actorId!;
          final legal = engine.legalActions(state);
          final action =
              await bots[actor]!.decide(engine.viewFor(state, actor), legal);
          if (!legal.any((candidate) => candidate == action)) {
            illegalActions++;
            break;
          }
          state = engine.apply(state, action);
        }
        if (illegalActions > 0) break;
      }
      if (game + 1 < gameCount) {
        state = engine.newGame(playerIds: ids, initialStack: 500);
      }
    }
    return BotGameResult(
      rounds: rounds,
      finalStacks: Map.unmodifiable(state.stacks),
      illegalActions: illegalActions,
    );
  }
}
