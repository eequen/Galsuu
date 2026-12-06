import 'dart:math';

import 'player.dart';
import '../cards.dart';
import '../evaluators.dart';
import '../games.dart';

/// Interface for all player types (human, bot, remote).
abstract class Player {
  /// Unique identifier for this player.
  String get id;

  /// Makes a decision based on the visible game state.
  /// Returns the chosen action.
  Future<Action> decide(PlayerView view, List<Action> legalActions);
}

enum BotDifficulty { easy, normal, hard }

enum BotPersonality { tight, loose, aggressive, bluffer }

abstract class StrategicalBot implements Player {
  @override
  final String id;
  final BotDifficulty difficulty;
  final BotPersonality personality;
  final Random random;

  StrategicalBot(
    this.id, {
    this.difficulty = BotDifficulty.normal,
    this.personality = BotPersonality.tight,
    Random? random,
  }) : random = random ?? Random.secure();

  bool get makesMistake =>
      difficulty == BotDifficulty.easy && random.nextInt(100) < 18;

  bool get isHard => difficulty == BotDifficulty.hard;

  Action chooseAmong(List<Action> actions);

  @override
  Future<Action> decide(PlayerView view, List<Action> legalActions) async {
    if (legalActions.isEmpty) {
      throw StateError('No legal actions for bot $id');
    }
    if (makesMistake) return legalActions[random.nextInt(legalActions.length)];
    return chooseAmong(legalActions);
  }

  bool _foldBias() =>
      personality == BotPersonality.tight ||
      (personality == BotPersonality.bluffer && random.nextInt(10) == 0);

  Action foldOrBet(List<Action> actions, double strength) {
    final folds = actions.whereType<FoldAction>().toList();
    final bets = actions.whereType<BetAction>().toList();
    if (bets.isEmpty) return folds.isEmpty ? actions.first : folds.first;

    var threshold = personality == BotPersonality.loose ? 0.35 : 0.55;
    if (personality == BotPersonality.aggressive) threshold -= 0.12;
    if (personality == BotPersonality.bluffer) threshold -= 0.08;
    if (strength < threshold) {
      if (folds.isNotEmpty && !_foldBias()) return bets.last;
      return folds.isEmpty ? bets.first : folds.first;
    }
    bets.sort((a, b) => b.amount.compareTo(a.amount));
    if (personality == BotPersonality.tight) {
      return bets.first.amount > viewBetLimit(bets) ? bets.first : bets.last;
    }
    return personality == BotPersonality.aggressive ? bets.last : bets.first;
  }

  int viewBetLimit(List<BetAction> bets) => bets.last.amount;
}

class FiveThreeBot extends StrategicalBot {
  final GameVariant variant;

  FiveThreeBot(
    super.id, {
    required this.variant,
    super.difficulty,
    super.personality,
    super.random,
  });

  @override
  Action chooseAmong(List<Action> actions) => foldOrBet(actions, _strength);

  PlayerView? _view;

  @override
  Future<Action> decide(PlayerView view, List<Action> legalActions) async {
    _view = view;
    return super.decide(view, legalActions);
  }

  double get _strength {
    final view = _view;
    if (view == null || view.holeCards.isEmpty) return 0;
    if (variant == GameVariant.fiveCards) {
      final rank = const Evaluator5().evaluate(view.holeCards).rank;
      final ranks = rank.value / HandRank5.straightFlush.value;
      final position = view.seatOrder.isEmpty
          ? 0.0
          : view.seatOrder.indexOf(view.playerId) / view.seatOrder.length;
      return (ranks * 0.8 + position * 0.2).clamp(0.0, 1.0);
    }
    final rank = const Evaluator3().evaluate(view.holeCards).rank;
    return rank.value / HandRank3.trio.value;
  }
}

class HoldemBot extends StrategicalBot {
  HoldemBot(
    super.id, {
    super.difficulty,
    super.personality,
    super.random,
  });

  PlayerView? _view;

  @override
  Future<Action> decide(PlayerView view, List<Action> legalActions) async {
    _view = view;
    return super.decide(view, legalActions);
  }

  @override
  Action chooseAmong(List<Action> actions) => foldOrBet(actions, _equity);

  double get _equity {
    final view = _view;
    if (view == null || view.holeCards.length != 2) return 0;

    final known = <Card>{...view.holeCards, ...view.publicCards};
    final deck =
        Deck.newDeck().cards.where((card) => !known.contains(card)).toList();
    final activeOpponents = view.allStacks.keys
        .where((id) => id != view.playerId && !(view.folded[id] ?? false))
        .length;
    if (activeOpponents == 0) return 1;

    final simulations = difficulty == BotDifficulty.hard
        ? 300
        : difficulty == BotDifficulty.normal
            ? 120
            : 30;
    var wins = 0;
    for (var simulation = 0; simulation < simulations; simulation++) {
      final remaining = [...deck]..shuffle(random);
      final community = [...view.publicCards];
      while (community.length < 5 && remaining.isNotEmpty) {
        community.add(remaining.removeLast());
      }
      final own = HoldemEvaluator.evaluate([...view.holeCards, ...community]);

      var won = true;
      for (var opponent = 0; opponent < activeOpponents; opponent++) {
        if (remaining.length < 2) break;
        final opponentCards = [remaining.removeLast(), remaining.removeLast()];
        final theirs =
            HoldemEvaluator.evaluate([...opponentCards, ...community]);
        if (compareHand5(theirs, own) > 0) {
          won = false;
          break;
        }
      }
      if (won) wins++;
    }
    final equity = wins / simulations;
    final potOdds =
        view.pot == 0 ? 0.0 : view.toCall / (view.pot + view.toCall);
    return isHard ? equity * 0.75 + (1 - potOdds) * 0.25 : equity;
  }
}

class PusoyBot {
  final BotDifficulty difficulty;
  final BotPersonality personality;
  final Random random;

  PusoyBot({
    this.difficulty = BotDifficulty.normal,
    this.personality = BotPersonality.tight,
    Random? random,
  }) : random = random ?? Random.secure();

  PusoyNaturalValue? natural(List<Card> cards) =>
      PusoyNaturalDetector.detector(cards);

  PusoyArrangement chooseArrangement(List<Card> cards) {
    if (cards.length != 13) {
      throw ArgumentError('Pusoy needs exactly 13 cards');
    }
    PusoyArrangement? best;
    var bestScore = -100000;
    for (var i = 0; i < cards.length - 4; i++) {
      for (var j = i + 1; j < cards.length - 3; j++) {
        for (var k = j + 1; k < cards.length - 2; k++) {
          for (var l = k + 1; l < cards.length - 1; l++) {
            for (var m = l + 1; m < cards.length; m++) {
              final backIndices = {i, j, k, l, m};
              final back = [
                for (var index = 0; index < cards.length; index++)
                  if (backIndices.contains(index)) cards[index],
              ];
              final remaining =
                  cards.where((card) => !back.contains(card)).toList();
              for (var a = 0; a < remaining.length - 4; a++) {
                for (var b = a + 1; b < remaining.length - 3; b++) {
                  for (var c = b + 1; c < remaining.length - 2; c++) {
                    for (var d = c + 1; d < remaining.length - 1; d++) {
                      for (var e = d + 1; e < remaining.length; e++) {
                        final middleIndices = {a, b, c, d, e};
                        final middle = [
                          for (var index = 0; index < remaining.length; index++)
                            if (middleIndices.contains(index)) remaining[index],
                        ];
                        final front = [
                          for (var index = 0; index < remaining.length; index++)
                            if (!middleIndices.contains(index))
                              remaining[index],
                        ];
                        final arrangement = PusoyArrangement(
                          back: back,
                          middle: middle,
                          front: front,
                        );
                        if (arrangement.isFoul) continue;
                        final score = arrangement.backResult.rank.value * 100 +
                            arrangement.middleResult.rank.value * 10 +
                            arrangement.frontResult.rank.value;
                        if (score > bestScore) {
                          bestScore = score;
                          best = arrangement;
                        }
                        if (difficulty == BotDifficulty.easy) break;
                      }
                    }
                  }
                }
              }
            }
          }
        }
      }
    }
    return best ??
        PusoyArrangement(
          back: cards.sublist(0, 5),
          middle: cards.sublist(5, 10),
          front: cards.sublist(10),
        );
  }
}

class TongitsBot extends StrategicalBot {
  TongitsBot(
    super.id, {
    super.difficulty,
    super.personality,
    super.random,
  });

  PlayerView? _view;

  @override
  Future<Action> decide(PlayerView view, List<Action> legalActions) async {
    _view = view;
    return super.decide(view, legalActions);
  }

  @override
  Action chooseAmong(List<Action> actions) {
    final view = _view;
    if (view == null) return actions[random.nextInt(actions.length)];
    final deadwood = TongitsRules.deadwoodCount(view.holeCards);
    final strength = (1 - (deadwood / 200).clamp(0.0, 1.0)).toDouble();
    return foldOrBet(actions, strength);
  }
}

/// Human player - decisions come from UI.
class HumanPlayer implements Player {
  @override
  final String id;

  HumanPlayer(this.id);

  @override
  Future<Action> decide(PlayerView view, List<Action> legalActions) async {
    // In a real implementation, this would wait for UI input
    // For now, return the first legal action as placeholder
    if (legalActions.isEmpty) {
      throw StateError('No legal actions for human player');
    }
    return legalActions.first;
  }
}

/// Bot player - makes random legal decisions.
/// Uses an injectable [Random] so games can be replayed from a seed.
class BotPlayer implements Player {
  @override
  final String id;

  final Random _random;

  BotPlayer(this.id, {Random? random}) : _random = random ?? Random();

  @override
  Future<Action> decide(PlayerView view, List<Action> legalActions) async {
    if (legalActions.isEmpty) {
      throw StateError('No legal actions for bot player');
    }
    // Random legal action
    return legalActions[_random.nextInt(legalActions.length)];
  }
}

/// Remote player - decisions come from network.
class RemotePlayer implements Player {
  @override
  final String id;

  RemotePlayer(this.id);

  @override
  Future<Action> decide(PlayerView view, List<Action> legalActions) async {
    // In a real implementation, this would wait for network message
    throw UnimplementedError('RemotePlayer not implemented yet');
  }
}
