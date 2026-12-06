// Text debug table for 5 Cards / 3 Cards: you vs basic bots.
//
// Run from core/:
//   dart run bin/play.dart                      # interactive, 5 Cards
//   dart run bin/play.dart --variant 3          # 3 Cards
//   dart run bin/play.dart --auto --seed 42     # bot-only smoke run
import 'dart:io';
import 'dart:math';

import 'package:galsuu_core/evaluators.dart';
import 'package:galsuu_core/games.dart';
import 'package:galsuu_core/players.dart';

Future<void> main(List<String> args) async {
  final opts = _Options.parse(args);
  if (opts == null) return; // help was printed

  final engine = FiveThreeEngine(
    variant: opts.variant,
    config: GameConfig(ante: opts.ante),
    seed: opts.seed,
  );
  final ids = ['you', for (var i = 1; i < opts.players; i++) 'bot$i'];

  Player makeBot(String id, int index) => BotPlayer(
        id,
        random: opts.seed != null ? Random(opts.seed! + index) : Random(),
      );
  final players = <String, Player>{
    for (var i = 0; i < ids.length; i++)
      ids[i]: opts.auto
          ? makeBot(ids[i], i)
          : (i == 0
              ? ConsolePlayer(ids[i], opts.variant)
              : makeBot(ids[i], i)),
  };

  var state = engine.newGame(playerIds: ids, initialStack: opts.stack);

  print('Galsuu — ${opts.variant} debug table');
  print('Players: ${ids.join(', ')} | ante ${opts.ante} | stack ${opts.stack}'
      '${opts.seed != null ? ' | seed ${opts.seed}' : ''}');
  print('At a prompt: type a bet amount, f to fold, q to quit.\n');

  var rounds = 0;
  while (rounds < opts.rounds) {
    final holders = [
      for (final e in state.stacks.entries)
        if (e.value > 0) e,
    ];
    if (holders.length <= 1) {
      print(holders.isEmpty
          ? 'Game over: no player holds money (pot ${state.pot} is stuck).'
          : 'Game over: ${holders.single.key} holds the money '
              '(${holders.single.value} of ${state.totalMoney}).');
      break;
    }
    if (!engine.canStartRound(state)) {
      print('Game over: nobody can afford the ante '
          '(pot ${state.pot}, stacks ${state.stacks}).');
      break;
    }

    final potBefore = state.pot;
    state = engine.startRound(state);
    rounds++;
    final potAfterStart = state.pot;
    print('=== Round ${state.roundNumber} ===');
    print(potAfterStart > potBefore
        ? 'Antes collected: pot $potBefore -> $potAfterStart'
        : 'Pot carried over: $potAfterStart');
    print('Turn order: ${state.roundOrder.join(' -> ')}');

    if (state.bettingOpen) {
      while (state.bettingOpen) {
        final actor = state.actorId!;
        final legal = engine.legalActions(state);
        if (actor == 'you' && !opts.auto) print('-- your turn --');
        final action = await players[actor]!
            .decide(engine.viewFor(state, actor), legal);
        state = engine.apply(state, action);
        print('  $actor: $action');
      }
      _printResult(state, potAfterStart);
    } else {
      // Auto-resolved on the deal (a lone actor), no actions were taken.
      _printResult(state, potAfterStart);
    }

    print('  ${state.stacks.entries.map((e) => '${e.key}: ${e.value}').join('  |  ')}');
    if (!opts.auto) {
      stdout.write('Enter for next round, q to quit: ');
      final line = stdin.readLineSync();
      if (line == null || line.trim().toLowerCase() == 'q') break;
      print('');
    }
  }
  if (rounds >= opts.rounds) print('Stopped after ${opts.rounds} rounds.');
}

void _printResult(GameState state, int potAfterStart) {
  final betsSum = state.bets.values.fold<int>(0, (a, b) => a + b);
  final potAtResolve = potAfterStart + betsSum;
  final winner = state.lastWinner;
  if (winner == null) {
    print('  No winner — pot ${state.pot} carries over.');
    return;
  }
  final received = potAtResolve - state.pot;
  if (state.bets.isEmpty) {
    print('  $winner takes the whole pot ($received) — nobody bet.');
  } else {
    print('  $winner wins $received at showdown. Pot left: ${state.pot}.');
  }
  // The showdown reveals every bettor's hand (the winner's, if nobody bet).
  final reveal = state.bets.isEmpty ? <String>[winner] : state.bettors;
  for (final p in reveal) {
    final cards = [for (final c in state.hands[p]!) c.shortName].join(' ');
    print('    $p: $cards (${_handName(state, p)})');
  }
  final out = {...state.folded, ...state.satOut};
  if (out.isNotEmpty) print('    out: ${out.join(', ')}');
}

String _handName(GameState state, String playerId) {
  final cards = state.hands[playerId];
  if (cards == null || cards.isEmpty) return '-';
  return state.variant == GameVariant.fiveCards
      ? const Evaluator5().evaluate(cards).rank.name
      : const Evaluator3().evaluate(cards).rank.name;
}

/// Interactive seat: shows only this seat's view and reads choices.
class ConsolePlayer implements Player {
  ConsolePlayer(this.id, this.variant);

  @override
  final String id;
  final GameVariant variant;

  @override
  Future<Action> decide(PlayerView view, List<Action> legalActions) async {
    final cards = [for (final c in view.holeCards) c.shortName].join(' ');
    print('  your stack: ${view.stack} | pot: ${view.pot} | '
        'hand: ${_viewHandName(view)}');
    print('  your cards: $cards');

    final bets = [
      for (final a in legalActions)
        if (a is BetAction) a.amount,
    ];
    if (bets.isEmpty) {
      print('  only fold is legal here'
          '${variant == GameVariant.fiveCards ? ' (a bet needs a pair or better)' : ''}'
          ' — auto-folding.');
      return const FoldAction();
    }
    final maxBet = bets.last;
    while (true) {
      stdout.write('  bet amount (multiples of ${view.ante}, max $maxBet) '
          "or 'f' to fold: ");
      final line = stdin.readLineSync();
      if (line == null) exit(0); // piped input ended
      final input = line.trim().toLowerCase();
      if (input == 'q' || input == 'quit') exit(0);
      if (input == 'f' || input == 'fold') return const FoldAction();
      final amount = int.tryParse(input);
      if (amount != null && bets.contains(amount)) return BetAction(amount);
      print('  pick one of: ${bets.join(', ')}');
    }
  }

  String _viewHandName(PlayerView view) {
    if (view.holeCards.isEmpty) return '-';
    return variant == GameVariant.fiveCards
        ? const Evaluator5().evaluate(view.holeCards).rank.name
        : const Evaluator3().evaluate(view.holeCards).rank.name;
  }
}

class _Options {
  const _Options({
    required this.variant,
    required this.players,
    required this.ante,
    required this.stack,
    required this.seed,
    required this.auto,
    required this.rounds,
  });

  final GameVariant variant;
  final int players;
  final int ante;
  final int stack;
  final int? seed;
  final bool auto;
  final int rounds;

  /// Parses args; prints usage and returns null on --help or bad input.
  static _Options? parse(List<String> args) {
    var variant = GameVariant.fiveCards;
    var players = 4;
    var ante = 2;
    var stack = 500;
    int? seed;
    var auto = false;
    var rounds = 100;

    for (var i = 0; i < args.length; i++) {
      final flag = args[i];
      String value() {
        if (i + 1 >= args.length) _usage('missing value for $flag');
        return args[++i];
      }

      switch (flag) {
        case '--variant':
        case '-v':
          final v = value();
          if (v == '5') {
            variant = GameVariant.fiveCards;
          } else if (v == '3') {
            variant = GameVariant.threeCards;
          } else {
            _usage('--variant must be 5 or 3');
          }
        case '--players':
        case '-p':
          players = int.tryParse(value()) ?? _usage('--players needs a number');
        case '--ante':
          ante = int.tryParse(value()) ?? _usage('--ante needs a number');
        case '--stack':
          stack = int.tryParse(value()) ?? _usage('--stack needs a number');
        case '--seed':
          seed = int.tryParse(value()) ?? _usage('--seed needs a number');
        case '--rounds':
          rounds = int.tryParse(value()) ?? _usage('--rounds needs a number');
        case '--auto':
          auto = true;
        case '--help':
        case '-h':
          _usage(null);
        default:
          _usage('unknown option: $flag');
      }
    }

    final max = variant == GameVariant.fiveCards ? 10 : 17;
    if (players < 2 || players > max) {
      _usage('--players must be 2..$max for $variant');
    }
    if (ante < 1) _usage('--ante must be at least 1');
    if (stack < 0) _usage('--stack cannot be negative');
    if (rounds < 1) _usage('--rounds must be at least 1');
    return _Options(
      variant: variant,
      players: players,
      ante: ante,
      stack: stack,
      seed: seed,
      auto: auto,
      rounds: rounds,
    );
  }
}

Never _usage(String? error) {
  if (error != null) stderr.writeln('error: $error\n');
  stdout.writeln('''
Usage: dart run bin/play.dart [options]
  --variant 5|3    game variant (default 5)
  --players N      seats at the table, you + bots (default 4)
  --ante N         ante amount (default 2)
  --stack N        starting stack for everyone (default 500)
  --seed N         seeded shuffle for reproducible games
  --rounds N       stop after N rounds (default 100)
  --auto           all-bot run, no prompts (smoke test)
  --help           show this help''');
  exit(error == null ? 0 : 64);
}
