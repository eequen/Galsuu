import '../cards/card.dart';

/// Action a player can take during betting.
sealed class Action {
  const Action();
}

/// Fold action.
class FoldAction extends Action {
  const FoldAction();

  @override
  bool operator ==(Object other) => other is FoldAction;

  @override
  int get hashCode => runtimeType.hashCode;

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
      other is BetAction &&
          runtimeType == other.runtimeType &&
          amount == other.amount;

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

  /// Whether this player is the current actor.
  bool get isMyTurn {
    if (currentTurnIndex < 0 || currentTurnIndex >= seatOrder.length) {
      return false;
    }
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

  /// Whether turn order stays the same after a round with no winner.
  /// Default (true) is the open-questions default; when false, the order
  /// resets to the original seat order instead.
  final bool keepOrderOnNoWinner;

  /// How many extra multiples of the winning bet come out of the pot.
  /// The winner gets their bet back plus `payoutMultiplier` times the bet,
  /// so the default of 1 matches the rules: "bet back plus an equal amount".
  final int payoutMultiplier;

  /// Turn timeout in milliseconds. When a human player's turn exceeds this,
  /// they auto-fold. Default 15 seconds (15000ms).
  final int turnTimeout;

  /// Bot thinking delay in milliseconds. Default 900ms.
  final int botDelay;

  const GameConfig({
    required this.ante,
    this.anteCollectionMultiplier = 2,
    this.maxPlayers5Cards = 10,
    this.maxPlayers3Cards = 17,
    this.keepOrderOnNoWinner = true,
    this.payoutMultiplier = 1,
    this.turnTimeout = 15000,
    this.botDelay = 900,
  })  : assert(ante > 0, 'ante must be positive'),
        assert(anteCollectionMultiplier > 0,
            'anteCollectionMultiplier must be positive'),
        assert(maxPlayers5Cards >= 2),
        assert(maxPlayers3Cards >= 2),
        assert(payoutMultiplier >= 0, 'payoutMultiplier cannot be negative'),
        assert(turnTimeout > 0, 'turnTimeout must be positive'),
        assert(botDelay >= 0, 'botDelay cannot be negative');

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GameConfig &&
          other.ante == ante &&
          other.anteCollectionMultiplier == anteCollectionMultiplier &&
          other.maxPlayers5Cards == maxPlayers5Cards &&
          other.maxPlayers3Cards == maxPlayers3Cards &&
          other.keepOrderOnNoWinner == keepOrderOnNoWinner &&
          other.payoutMultiplier == payoutMultiplier &&
          other.turnTimeout == turnTimeout &&
          other.botDelay == botDelay);

  @override
  int get hashCode => Object.hash(
        ante,
        anteCollectionMultiplier,
        maxPlayers5Cards,
        maxPlayers3Cards,
        keepOrderOnNoWinner,
        payoutMultiplier,
        turnTimeout,
        botDelay,
      );

  @override
  String toString() =>
      'GameConfig(ante: $ante, payout: $payoutMultiplier, timeout: ${turnTimeout}ms, botDelay: ${botDelay}ms, ...)';
}

/// How fast the table moves. All durations are milliseconds and are tunable.
/// Defaults are deliberately unhurried so every action can be followed.
class PacingConfig {
  const PacingConfig({
    this.botDelay = 900,
    this.dealDelay = 300,
    this.revealDelay = 700,
    this.streetDelay = 1000,
  })  : assert(botDelay >= 0),
        assert(dealDelay >= 0),
        assert(revealDelay >= 0),
        assert(streetDelay >= 0);

  /// Pause before a bot acts.
  final int botDelay;

  /// Pause between cards while dealing.
  final int dealDelay;

  /// Pause between hands while revealing a showdown.
  final int revealDelay;

  /// Pause before a new Hold'em board street is revealed.
  final int streetDelay;

  Duration get bot => Duration(milliseconds: botDelay);
  Duration get deal => Duration(milliseconds: dealDelay);
  Duration get reveal => Duration(milliseconds: revealDelay);
  Duration get street => Duration(milliseconds: streetDelay);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PacingConfig &&
          other.botDelay == botDelay &&
          other.dealDelay == dealDelay &&
          other.revealDelay == revealDelay &&
          other.streetDelay == streetDelay);

  @override
  int get hashCode =>
      Object.hash(botDelay, dealDelay, revealDelay, streetDelay);

  @override
  String toString() =>
      'PacingConfig(bot: ${botDelay}ms, deal: ${dealDelay}ms, reveal: ${revealDelay}ms, street: ${streetDelay}ms)';
}
