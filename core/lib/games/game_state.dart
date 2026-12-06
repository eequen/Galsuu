import 'package:collection/collection.dart';

import '../cards/card.dart';
import '../players/player.dart';
import 'game_variant.dart';

/// Immutable state of a 5 Cards / 3 Cards game.
///
/// The engine is a deterministic state machine: `state + action -> new state`.
/// A round is dealt with [FiveThreeEngine.startRound]; betting progresses with
/// [FiveThreeEngine.apply]; the showdown and the "nobody bet" rule resolve
/// automatically inside those transitions.
class GameState {
  const GameState({
    required this.variant,
    required this.config,
    required this.roundNumber,
    required this.seatOrder,
    required this.turnOrder,
    required this.roundOrder,
    required this.pot,
    required this.stacks,
    required this.hands,
    required this.satOut,
    required this.folded,
    required this.bets,
    required this.allIn,
    required this.turnIndex,
    required this.bettingOpen,
    required this.lastWinner,
    required this.actionLog,
  });

  /// The rules variant this game is played under.
  final GameVariant variant;

  /// Tunable rules (ante, payouts, caps).
  final GameConfig config;

  /// 0 before the first round, then the number of rounds dealt so far.
  final int roundNumber;

  /// Fixed seat order (player IDs in creation order).
  final List<String> seatOrder;

  /// Standing acting order: the previous winner acts last. Rotated from
  /// [seatOrder] whenever a round has a winner; unchanged after a no-winner
  /// round when [GameConfig.keepOrderOnNoWinner] is true.
  final List<String> turnOrder;

  /// Actors of the current/last round: [turnOrder] minus players who sat out.
  /// Indexed by [turnIndex] while betting is open.
  final List<String> roundOrder;

  /// Money in the pot.
  final int pot;

  /// Stack per player.
  final Map<String, int> stacks;

  /// Cards dealt this round, per player. Players who sat out have no cards.
  final Map<String, List<Card>> hands;

  /// Players who could not afford the ante and sat this round out.
  final Set<String> satOut;

  /// Players who folded this round.
  final Set<String> folded;

  /// Bet amount this round, per bettor (one action per player per round).
  final Map<String, int> bets;

  /// Players whose bet equaled the pot when they bet (rules-defined all-in).
  final Set<String> allIn;

  /// Index into [roundOrder] of the player to act; -1 when not betting.
  final int turnIndex;

  /// True while a round is in progress (cards dealt, awaiting actions).
  final bool bettingOpen;

  /// Winner of the most recent round; null after a no-winner round.
  final String? lastWinner;

  /// Every player action applied so far, for history and replay.
  final List<({String playerId, Action action})> actionLog;

  /// Player whose turn it is, or null when betting is not open.
  String? get actorId {
    if (!bettingOpen || turnIndex < 0 || turnIndex >= roundOrder.length) {
      return null;
    }
    return roundOrder[turnIndex];
  }

  /// Players who have bet this round, in acting order.
  List<String> get bettors => [
        for (final p in roundOrder)
          if ((bets[p] ?? 0) > 0) p,
      ];

  /// Total money held by the engine (stacks + pot); constant across a game.
  int get totalMoney =>
      stacks.values.fold<int>(0, (sum, s) => sum + s) + pot;

  GameState copyWith({
    GameVariant? variant,
    GameConfig? config,
    int? roundNumber,
    List<String>? seatOrder,
    List<String>? turnOrder,
    List<String>? roundOrder,
    int? pot,
    Map<String, int>? stacks,
    Map<String, List<Card>>? hands,
    Set<String>? satOut,
    Set<String>? folded,
    Map<String, int>? bets,
    Set<String>? allIn,
    int? turnIndex,
    bool? bettingOpen,
    Object? lastWinner = _unset,
    List<({String playerId, Action action})>? actionLog,
  }) {
    return GameState(
      variant: variant ?? this.variant,
      config: config ?? this.config,
      roundNumber: roundNumber ?? this.roundNumber,
      seatOrder: seatOrder ?? this.seatOrder,
      turnOrder: turnOrder ?? this.turnOrder,
      roundOrder: roundOrder ?? this.roundOrder,
      pot: pot ?? this.pot,
      stacks: stacks ?? this.stacks,
      hands: hands ?? this.hands,
      satOut: satOut ?? this.satOut,
      folded: folded ?? this.folded,
      bets: bets ?? this.bets,
      allIn: allIn ?? this.allIn,
      turnIndex: turnIndex ?? this.turnIndex,
      bettingOpen: bettingOpen ?? this.bettingOpen,
      lastWinner: identical(lastWinner, _unset)
          ? this.lastWinner
          : lastWinner as String?,
      actionLog: actionLog ?? this.actionLog,
    );
  }

  static const _unset = Object();

  static final _deep = const DeepCollectionEquality();

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! GameState) return false;
    return other.variant == variant &&
        other.config == config &&
        other.roundNumber == roundNumber &&
        _deep.equals(other.seatOrder, seatOrder) &&
        _deep.equals(other.turnOrder, turnOrder) &&
        _deep.equals(other.roundOrder, roundOrder) &&
        other.pot == pot &&
        _deep.equals(other.stacks, stacks) &&
        _deep.equals(other.hands, hands) &&
        _deep.equals(other.satOut, satOut) &&
        _deep.equals(other.folded, folded) &&
        _deep.equals(other.bets, bets) &&
        _deep.equals(other.allIn, allIn) &&
        other.turnIndex == turnIndex &&
        other.bettingOpen == bettingOpen &&
        other.lastWinner == lastWinner &&
        _deep.equals(other.actionLog, actionLog);
  }

  @override
  int get hashCode => Object.hash(
        variant,
        config,
        roundNumber,
        pot,
        turnIndex,
        bettingOpen,
        lastWinner,
        _deep.hash(seatOrder),
        _deep.hash(turnOrder),
        _deep.hash(roundOrder),
        _deep.hash(stacks),
        _deep.hash(hands),
        _deep.hash(satOut),
        _deep.hash(folded),
        _deep.hash(bets),
        _deep.hash(allIn),
        _deep.hash(actionLog),
      );

  @override
  String toString() =>
      'GameState(round: $roundNumber, pot: $pot, betting: $bettingOpen, '
      'turn: $actorId, winner: $lastWinner)';
}
