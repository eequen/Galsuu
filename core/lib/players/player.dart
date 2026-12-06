import '../cards/card.dart';

/// Action a player can take during betting.
sealed class Action {
  const Action();
}

/// Fold action.
class FoldAction extends Action {
  const FoldAction();
  @override
  String toString() => 'Fold';
}

/// Bet action with amount.
class BetAction extends Action {
  final int amount;

  const BetAction(this.amount);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BetAction && runtimeType == other.runtimeType && amount == other.amount;

  @override
  int get hashCode => amount.hashCode;

  @override
  String toString() => 'Bet($amount)';
}

/// View of the game state visible to a specific player.
/// Contains only information that player is allowed to see.
class PlayerView {
  /// Unique ID of this player.
  final String playerId;

  /// This player's hole cards (face down).
  final List<Card> holeCards;

  /// Community/public cards (face up). Empty for 5/3 Cards.
  final List<Card> publicCards;

  /// Current pot size.
  final int pot;

  /// This player's current stack (money).
  final int stack;

  /// Stacks of all players (by playerId).
  final Map<String, int> allStacks;

  /// Current bet amounts for each player in this round (by playerId).
  final Map<String, int> currentBets;

  /// Total amount each player has bet in this hand (by playerId).
  final Map<String, int> totalBets;

  /// Whether each player has folded (by playerId).
  final Map<String, bool> folded;

  /// Index of the player whose turn it is (in seat order).
  final int currentTurnIndex;

  /// List of player IDs in seat order.
  final List<String> seatOrder;

  /// The ante amount for this game.
  final int ante;

  /// History of actions taken this round (most recent last).
  final List<({String playerId, Action action})> actionHistory;

  /// Configuration values.
  final GameConfig config;

  const PlayerView({
    required this.playerId,
    required this.holeCards,
    required this.publicCards,
    required this.pot,
    required this.stack,
    required this.allStacks,
    required this.currentBets,
    required this.totalBets,
    required this.folded,
    required this.currentTurnIndex,
    required this.seatOrder,
    required this.ante,
    required this.actionHistory,
    required this.config,
  });

  /// Returns the list of legal actions for this player.
  List<Action> get legalActions {
    // If already acted this round and not facing a new bet, can only check/fold
    // This is simplified - actual logic depends on game state
    return [const FoldAction()];
  }

  /// Whether this player is the current actor.
  bool get isMyTurn {
    if (currentTurnIndex < 0 || currentTurnIndex >= seatOrder.length) return false;
    return seatOrder[currentTurnIndex] == playerId;
  }

  /// Whether this player has folded.
  bool get isFolded => folded[playerId] ?? false;

  /// Whether this player is all-in.
  bool get isAllIn => stack == 0;

  /// Maximum bet this player can make (their stack).
  int get maxBet => stack;

  /// Minimum bet (ante) if betting.
  int get minBet => ante;

  /// Current bet to call (difference between highest bet and this player's bet).
  int get toCall {
    final maxBet = currentBets.values.fold(0, (a, b) => a > b ? a : b);
    final myBet = currentBets[playerId] ?? 0;
    return maxBet - myBet;
  }
}

/// Game configuration values.
class GameConfig {
  /// Ante amount.
  final int ante;

  /// Multiplier for ante collection threshold (pot < ante * playerCount * multiplier).
  final int anteCollectionMultiplier;

  /// Maximum players for 5 Cards.
  final int maxPlayers5Cards;

  /// Maximum players for 3 Cards.
  final int maxPlayers3Cards;

  const GameConfig({
    required this.ante,
    this.anteCollectionMultiplier = 2,
    this.maxPlayers5Cards = 10,
    this.maxPlayers3Cards = 17,
  });
}