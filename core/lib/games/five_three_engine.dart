import 'dart:math';

import '../cards.dart';
import '../evaluators.dart';
import '../players.dart';
import 'game_state.dart';
import 'game_variant.dart';

/// Rules engine for 5 Cards and 3 Cards (one state machine, two variants).
///
/// Deterministic: `state + action -> new state`. Every action is validated
/// against [legalActions]. Pass a [seed] for a reproducible shuffle
/// (tests and replay); leave it null for the cryptographically secure RNG.
class FiveThreeEngine {
  FiveThreeEngine({
    required this.variant,
    required this.config,
    this.seed,
  });

  /// The rules variant played by this engine.
  final GameVariant variant;

  /// Tunable rules used to seed new games (rounds read [GameState.config]).
  final GameConfig config;

  /// Seed for a deterministic shuffle; null means a secure shuffle.
  final int? seed;

  /// Minimum number of players for every variant.
  static const int minPlayers = 2;

  /// Creates the initial state before the first round.
  ///
  /// [initialStacks] overrides [initialStack] per player (for tests).
  GameState newGame({
    required List<String> playerIds,
    int initialStack = 1000,
    Map<String, int>? initialStacks,
  }) {
    final maxPlayers = variant == GameVariant.fiveCards
        ? config.maxPlayers5Cards
        : config.maxPlayers3Cards;
    if (playerIds.length < minPlayers) {
      throw ArgumentError(
          'Need at least $minPlayers players, got ${playerIds.length}');
    }
    if (playerIds.length > maxPlayers) {
      throw ArgumentError(
          '$variant supports at most $maxPlayers players, got ${playerIds.length}');
    }
    if (playerIds.toSet().length != playerIds.length) {
      throw ArgumentError('Duplicate player ids: $playerIds');
    }
    if (initialStack < 0) {
      throw ArgumentError('initialStack cannot be negative: $initialStack');
    }
    if (initialStacks != null) {
      for (final entry in initialStacks.entries) {
        if (!playerIds.contains(entry.key)) {
          throw ArgumentError('Unknown player in initialStacks: ${entry.key}');
        }
        if (entry.value < 0) {
          throw ArgumentError('Negative stack for ${entry.key}');
        }
      }
    }
    final stacks = {
      for (final id in playerIds) id: initialStacks?[id] ?? initialStack,
    };
    return GameState(
      variant: variant,
      config: config,
      roundNumber: 0,
      seatOrder: List.unmodifiable(playerIds),
      turnOrder: List.unmodifiable(playerIds),
      roundOrder: List.unmodifiable(playerIds),
      pot: 0,
      stacks: Map.unmodifiable(stacks),
      hands: const {},
      satOut: const {},
      folded: const {},
      bets: const {},
      allIn: const {},
      turnIndex: -1,
      bettingOpen: false,
      lastWinner: null,
      actionLog: const [],
    );
  }

  /// Ante threshold: the pot is refilled while it holds less than
  /// `ante * playerCount * multiplier` ([GameConfig.anteCollectionMultiplier]).
  int anteThreshold(GameState state) =>
      state.config.ante *
      state.seatOrder.length *
      state.config.anteCollectionMultiplier;

  /// True when a new round can be dealt: nobody is mid-round and, if the pot
  /// is below the ante threshold, at least one player can pay the ante.
  bool canStartRound(GameState state) {
    if (state.bettingOpen) return false;
    if (state.pot >= anteThreshold(state)) return true;
    return state.turnOrder.any((p) => state.stacks[p]! >= state.config.ante);
  }

  /// Deals the next round: collects the ante when the pot is too small,
  /// sits out players who cannot afford it, shuffles one deck and deals.
  ///
  /// Returns [state] unchanged when the round cannot be played (nobody can
  /// afford the ante); callers should treat that as game over.
  GameState startRound(GameState state) {
    if (state.bettingOpen) {
      throw StateError('Round ${state.roundNumber} is still in progress');
    }
    if (!canStartRound(state)) return state;

    final cfg = state.config;
    final turnOrder = _nextTurnOrder(state);
    var pot = state.pot;
    final stacks = Map<String, int>.of(state.stacks);
    final satOut = <String>{};
    if (pot < anteThreshold(state)) {
      for (final p in turnOrder) {
        if (stacks[p]! < cfg.ante) satOut.add(p);
      }
      for (final p in turnOrder) {
        if (satOut.contains(p)) continue;
        stacks[p] = stacks[p]! - cfg.ante;
        pot += cfg.ante;
      }
    }

    final roundOrder = [
      for (final p in turnOrder)
        if (!satOut.contains(p)) p,
    ];

    var deck = _shuffledDeck(state.roundNumber + 1);
    final hands = <String, List<Card>>{};
    for (final p in state.seatOrder) {
      if (satOut.contains(p)) continue;
      final deal = deck.deal(state.variant.cardsPerHand);
      hands[p] = deal.dealt;
      deck = deal.remaining;
    }

    final next = state.copyWith(
      roundNumber: state.roundNumber + 1,
      pot: pot,
      stacks: stacks,
      turnOrder: turnOrder,
      roundOrder: roundOrder,
      hands: hands,
      satOut: satOut,
      folded: const {},
      bets: const {},
      allIn: const {},
      turnIndex: 0,
      bettingOpen: true,
    );
    return _autoResolve(next);
  }

  /// Actions the current actor may take right now. Empty when nobody is to act.
  ///
  /// In 5 Cards a high-card hand auto-folds: fold is its only legal action.
  /// Bets are multiples of the ante, never more than the pot or the stack.
  List<Action> legalActions(GameState state) {
    final actor = state.actorId;
    if (actor == null) return const [];
    final actions = <Action>[const FoldAction()];
    if (state.variant == GameVariant.fiveCards) {
      final hand = const Evaluator5().evaluate(state.hands[actor]!);
      if (hand.rank == HandRank5.highCard) return actions;
    }
    final stack = state.stacks[actor]!;
    final maxBet = stack < state.pot ? stack : state.pot;
    for (var amount = state.config.ante;
        amount <= maxBet;
        amount += state.config.ante) {
      actions.add(BetAction(amount));
    }
    return actions;
  }

  /// Applies the current actor's [action], resolving the round when it ends:
  /// a showdown among bettors, or the "nobody bet" rule at the last actor.
  GameState apply(GameState state, Action action) {
    final actor = state.actorId;
    if (actor == null) {
      throw StateError('No betting in progress (round ${state.roundNumber})');
    }
    final legal = legalActions(state);
    if (!legal.any((a) => a == action)) {
      throw ArgumentError('Illegal action for $actor: $action (legal: $legal)');
    }

    GameState next;
    if (action is FoldAction) {
      next = state.copyWith(folded: {...state.folded, actor});
    } else {
      final bet = action as BetAction;
      final potBefore = state.pot;
      next = state.copyWith(
        pot: potBefore + bet.amount,
        stacks: {...state.stacks, actor: state.stacks[actor]! - bet.amount},
        bets: {...state.bets, actor: bet.amount},
        allIn: bet.amount == potBefore
            ? {...state.allIn, actor}
            : state.allIn,
      );
    }
    next = next.copyWith(
      turnIndex: next.turnIndex + 1,
      actionLog: [...next.actionLog, (playerId: actor, action: action)],
    );
    return _autoResolve(next);
  }

  /// What [playerId] may see at this seat: own cards only, plus pot, stacks,
  /// bets, history, and turn order. Never another player's hand.
  PlayerView viewFor(GameState state, String playerId) {
    final order =
        state.roundOrder.isNotEmpty ? state.roundOrder : state.turnOrder;
    final actor = state.actorId;
    return PlayerView(
      playerId: playerId,
      holeCards: state.hands[playerId] ?? const [],
      publicCards: const [],
      pot: state.pot,
      stack: state.stacks[playerId] ?? 0,
      allStacks: Map.unmodifiable(state.stacks),
      currentBets: {for (final p in state.seatOrder) p: state.bets[p] ?? 0},
      totalBets: {for (final p in state.seatOrder) p: state.bets[p] ?? 0},
      folded: {
        for (final p in state.seatOrder)
          p: state.folded.contains(p) || state.satOut.contains(p),
      },
      currentTurnIndex: actor == null ? -1 : order.indexOf(actor),
      seatOrder: order,
      ante: state.config.ante,
      actionHistory: state.actionLog,
      config: state.config,
    );
  }

  /// Replays a recorded action log from a fresh game, reopening rounds
  /// wherever the log continues after a round ended. Same seed and same log
  /// always rebuild the same final state.
  GameState replay(
    List<({String playerId, Action action})> log, {
    required List<String> playerIds,
    int initialStack = 1000,
    Map<String, int>? initialStacks,
  }) {
    var state = newGame(
      playerIds: playerIds,
      initialStack: initialStack,
      initialStacks: initialStacks,
    );
    for (final entry in log) {
      if (!state.bettingOpen) state = startRound(state);
      state = apply(state, entry.action);
    }
    return state;
  }

  /// Next round's acting order: the round's winner acts last and the seat
  /// after them acts first. With no winner the order stays the same
  /// ([GameConfig.keepOrderOnNoWinner]), otherwise it resets to seat order.
  List<String> _nextTurnOrder(GameState state) {
    final winner = state.lastWinner;
    if (winner == null) {
      return state.config.keepOrderOnNoWinner
          ? state.turnOrder
          : state.seatOrder;
    }
    final winnerIndex = state.seatOrder.indexOf(winner);
    return [
      ...state.seatOrder.sublist(winnerIndex + 1),
      ...state.seatOrder.sublist(0, winnerIndex + 1),
    ];
  }

  Deck _shuffledDeck(int round) {    final deck = Deck.newDeck();
    if (seed == null) return deck.shuffle(); // secure RNG (AGENTS.md rule 4)
    return deck.shuffle(random: Random(seed! + round));
  }

  /// Resolves automatically whenever the turn reaches the last actor with no
  /// bets yet, or passes the end of the acting order (showdown).
  GameState _autoResolve(GameState state) {
    if (!state.bettingOpen || state.roundOrder.isEmpty) return state;
    if (state.turnIndex >= state.roundOrder.length) {
      return _resolveShowdown(state);
    }
    final isLastActor = state.turnIndex == state.roundOrder.length - 1;
    if (isLastActor && state.bets.isEmpty) return _resolveNoBets(state);
    return state;
  }

  /// Only bettors are compared; the winner gets their bet back plus an equal
  /// amount from the pot (losing bets stay in the pot). A sole bettor wins
  /// with the same payout.
  GameState _resolveShowdown(GameState state) {
    final bettors = state.bettors;
    String? winner;
    if (bettors.length == 1) {
      winner = bettors.single;
    } else if (bettors.length > 1) {
      winner = _bestHandOwner(state, bettors);
    }
    var pot = state.pot;
    final stacks = Map<String, int>.of(state.stacks);
    if (winner != null) {
      final payout =
          state.bets[winner]! * (1 + state.config.payoutMultiplier);
      final paid = payout > pot ? pot : payout; // defensive clamp
      stacks[winner] = stacks[winner]! + paid;
      pot -= paid;
    }
    return state.copyWith(
      pot: pot,
      stacks: stacks,
      bettingOpen: false,
      lastWinner: winner,
      turnIndex: -1,
    );
  }

  /// Nobody bet and it is the last actor's turn: in 3 Cards he wins the whole
  /// pot automatically; in 5 Cards only with a pair or better, otherwise the
  /// round ends with no winner.
  GameState _resolveNoBets(GameState state) {
    final last = state.roundOrder.last;
    String? winner;
    if (state.variant == GameVariant.threeCards) {
      winner = last;
    } else {
      final hand = const Evaluator5().evaluate(state.hands[last]!);
      if (hand.rank != HandRank5.highCard) winner = last;
    }
    var pot = state.pot;
    final stacks = Map<String, int>.of(state.stacks);
    if (winner != null) {
      stacks[winner] = stacks[winner]! + pot;
      pot = 0;
    }
    return state.copyWith(
      pot: pot,
      stacks: stacks,
      bettingOpen: false,
      lastWinner: winner,
      turnIndex: -1,
    );
  }

  String _bestHandOwner(GameState state, List<String> bettors) {
    if (state.variant == GameVariant.fiveCards) {
      final results = [
        for (final p in bettors) const Evaluator5().evaluate(state.hands[p]!)
      ];
      return bettors[findBestHand5(results)];
    }
    final results = [
      for (final p in bettors) const Evaluator3().evaluate(state.hands[p]!)
    ];
    return bettors[findBestHand3(results)];
  }
}
