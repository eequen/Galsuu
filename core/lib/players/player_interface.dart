import 'dart:math';

import 'player.dart';

/// Interface for all player types (human, bot, remote).
abstract class Player {
  /// Unique identifier for this player.
  String get id;

  /// Makes a decision based on the visible game state.
  /// Returns the chosen action.
  Future<Action> decide(PlayerView view, List<Action> legalActions);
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