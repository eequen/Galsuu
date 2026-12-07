import 'dart:math';

import '../cards.dart';
import 'tongits_engine.dart';

enum TongitsTurnPhase {
  initialDiscard,
  draw,
  meld,
  discard,
  response,
  finished
}

enum TongitsWinType { tongits, drawCall, stockExhausted }

sealed class TongitsAction {
  const TongitsAction();
}

class TongitsDrawStock extends TongitsAction {
  const TongitsDrawStock();
}

/// Take the top discard only as part of a meld made immediately.
class TongitsTakeDiscardMeld extends TongitsAction {
  final List<Card> meld;

  const TongitsTakeDiscardMeld(this.meld);
}

class TongitsLayMeld extends TongitsAction {
  final List<Card> cards;

  const TongitsLayMeld(this.cards);
}

class TongitsSapaw extends TongitsAction {
  final Card card;
  final int meldIndex;

  const TongitsSapaw(this.card, this.meldIndex);
}

class TongitsDiscard extends TongitsAction {
  final Card card;

  const TongitsDiscard(this.card);
}

class TongitsCallDraw extends TongitsAction {
  const TongitsCallDraw();
}

class TongitsDrawResponse extends TongitsAction {
  final bool challenge;

  const TongitsDrawResponse({required this.challenge});
}

class TongitsConfig {
  final int ante;
  final int tongitsBonus;
  final int hiddenHandBonus;
  final int burntBonus;

  const TongitsConfig({
    this.ante = 2,
    this.tongitsBonus = 0,
    this.hiddenHandBonus = 0,
    this.burntBonus = 0,
  })  : assert(ante > 0),
        assert(tongitsBonus >= 0),
        assert(hiddenHandBonus >= 0),
        assert(burntBonus >= 0);
}

class TongitsMeld {
  final String ownerId;
  final List<Card> cards;

  TongitsMeld({required this.ownerId, required List<Card> cards})
      : cards = List.unmodifiable(cards);
}

class TongitsResult {
  final String winnerId;
  final TongitsWinType type;
  final Map<String, int> deadwood;
  final Map<String, int> pointChanges;

  const TongitsResult({
    required this.winnerId,
    required this.type,
    required this.deadwood,
    required this.pointChanges,
  });
}

class TongitsGameState {
  final List<String> playerIds;
  final Map<String, List<Card>> hands;
  final List<Card> stock;
  final List<Card> discardPile;
  final List<TongitsMeld> melds;
  final Set<String> playersWithMeld;
  final int dealerIndex;
  final String? actorId;
  final TongitsTurnPhase phase;
  final String? drawCaller;
  final List<String> drawResponders;
  final List<String> challengers;
  final TongitsResult? result;
  final TongitsConfig config;

  const TongitsGameState({
    required this.playerIds,
    required this.hands,
    required this.stock,
    required this.discardPile,
    required this.melds,
    required this.playersWithMeld,
    required this.dealerIndex,
    required this.actorId,
    required this.phase,
    required this.drawCaller,
    required this.drawResponders,
    required this.challengers,
    required this.result,
    required this.config,
  });

  bool get isComplete => phase == TongitsTurnPhase.finished;
  Card? get topDiscard => discardPile.isEmpty ? null : discardPile.last;
  int deadwoodFor(String playerId) =>
      TongitsRules.deadwoodCount(hands[playerId] ?? const []);
}

/// Complete three-player Tongits round engine for solo and local play.
///
/// Rules that the project marks as unconfirmed remain configurable. The
/// default payout includes only the ante; optional bonuses default to zero.
class TongitsGame {
  final List<String> playerIds;
  final TongitsConfig config;
  final int? seed;

  TongitsGame({
    required List<String> playerIds,
    this.config = const TongitsConfig(),
    this.seed,
  }) : playerIds = List.unmodifiable(playerIds) {
    if (playerIds.length != 3 || playerIds.toSet().length != 3) {
      throw ArgumentError('Tongits requires exactly three unique players');
    }
  }

  TongitsGameState newGame({int dealerIndex = 0}) {
    if (dealerIndex < 0 || dealerIndex >= playerIds.length) {
      throw ArgumentError.value(dealerIndex, 'dealerIndex');
    }
    var deck = Deck.newDeck().shuffle(
      random: seed == null ? Random.secure() : Random(seed!),
    );
    final hands = <String, List<Card>>{};
    for (var index = 0; index < playerIds.length; index++) {
      final deal = deck.deal(index == dealerIndex ? 13 : 12);
      hands[playerIds[index]] = deal.dealt;
      deck = deal.remaining;
    }
    return TongitsGameState(
      playerIds: playerIds,
      hands: {
        for (final entry in hands.entries)
          entry.key: List.unmodifiable(entry.value),
      },
      stock: deck.cards,
      discardPile: const [],
      melds: const [],
      playersWithMeld: const {},
      dealerIndex: dealerIndex,
      actorId: playerIds[dealerIndex],
      phase: TongitsTurnPhase.initialDiscard,
      drawCaller: null,
      drawResponders: const [],
      challengers: const [],
      result: null,
      config: config,
    );
  }

  List<TongitsAction> legalActions(TongitsGameState state) {
    if (state.isComplete || state.actorId == null) return const [];
    final actor = state.actorId!;
    final hand = state.hands[actor]!;
    switch (state.phase) {
      case TongitsTurnPhase.initialDiscard:
      case TongitsTurnPhase.discard:
        return List.unmodifiable([
          for (final card in hand) TongitsDiscard(card),
        ]);
      case TongitsTurnPhase.draw:
        final actions = <TongitsAction>[];
        if (state.stock.isNotEmpty) actions.add(const TongitsDrawStock());
        final discard = state.topDiscard;
        if (discard != null) {
          for (final meld in _meldsUsingDiscard(hand, discard)) {
            actions.add(TongitsTakeDiscardMeld(meld));
          }
        }
        if (_hasOwnedMeld(state, actor)) actions.add(const TongitsCallDraw());
        return List.unmodifiable(actions);
      case TongitsTurnPhase.meld:
        final actions = <TongitsAction>[
          for (final card in hand) TongitsDiscard(card)
        ];
        for (final meld in _validMelds(hand)) {
          actions.add(TongitsLayMeld(meld));
        }
        for (var index = 0; index < state.melds.length; index++) {
          for (final card in hand) {
            if (TongitsRules.canSapaw(card, state.melds[index].cards)) {
              actions.add(TongitsSapaw(card, index));
            }
          }
        }
        if (_hasOwnedMeld(state, actor)) actions.add(const TongitsCallDraw());
        return List.unmodifiable(actions);
      case TongitsTurnPhase.response:
        return const [
          TongitsDrawResponse(challenge: false),
          TongitsDrawResponse(challenge: true),
        ];
      case TongitsTurnPhase.finished:
        return const [];
    }
  }

  TongitsGameState apply(TongitsGameState state, TongitsAction action) {
    final actor = state.actorId;
    if (actor == null || state.isComplete) {
      throw StateError('The Tongits round is complete');
    }
    if (!_containsAction(legalActions(state), action)) {
      throw ArgumentError('Illegal Tongits action: $action');
    }
    switch (action) {
      case TongitsDrawStock():
        final card = state.stock.first;
        return _copy(
          state,
          hands: {
            ...state.hands,
            actor: [...state.hands[actor]!, card]
          },
          stock: state.stock.skip(1).toList(),
          phase: TongitsTurnPhase.meld,
        );
      case TongitsTakeDiscardMeld(:final meld):
        final discard = state.topDiscard!;
        final fromHand = meld.where((card) => card != discard).toList();
        final hands = Map<String, List<Card>>.of(state.hands)
          ..[actor] = _removeCards(state.hands[actor]!, fromHand);
        final melds = [
          ...state.melds,
          TongitsMeld(ownerId: actor, cards: meld),
        ];
        return _finishIfOut(
          _copy(
            state,
            hands: hands,
            discardPile:
                state.discardPile.sublist(0, state.discardPile.length - 1),
            melds: melds,
            playersWithMeld: {...state.playersWithMeld, actor},
            phase: TongitsTurnPhase.meld,
          ),
          actor,
        );
      case TongitsLayMeld(:final cards):
        final hands = Map<String, List<Card>>.of(state.hands)
          ..[actor] = _removeCards(state.hands[actor]!, cards);
        return _finishIfOut(
          _copy(
            state,
            hands: hands,
            melds: [
              ...state.melds,
              TongitsMeld(ownerId: actor, cards: cards),
            ],
            playersWithMeld: {...state.playersWithMeld, actor},
          ),
          actor,
        );
      case TongitsSapaw(:final card, :final meldIndex):
        final hands = Map<String, List<Card>>.of(state.hands)
          ..[actor] = _removeCards(state.hands[actor]!, [card]);
        final melds = List<TongitsMeld>.of(state.melds);
        final old = melds[meldIndex];
        melds[meldIndex] = TongitsMeld(
          ownerId: old.ownerId,
          cards: [...old.cards, card],
        );
        return _finishIfOut(
          _copy(
            state,
            hands: hands,
            melds: melds,
            playersWithMeld: {...state.playersWithMeld, actor},
          ),
          actor,
        );
      case TongitsDiscard(:final card):
        final hand = _removeCards(state.hands[actor]!, [card]);
        if (hand.isEmpty) {
          final hands = Map<String, List<Card>>.of(state.hands)..[actor] = hand;
          return _finish(
            _copy(
              state,
              hands: hands,
              discardPile: [...state.discardPile, card],
            ),
            actor,
            TongitsWinType.tongits,
          );
        }
        final next = _nextPlayer(actor);
        final hands = Map<String, List<Card>>.of(state.hands)..[actor] = hand;
        final nextState = _copy(
          state,
          hands: hands,
          discardPile: [...state.discardPile, card],
          actorId: next,
          phase: TongitsTurnPhase.draw,
          drawCaller: null,
          drawResponders: const [],
          challengers: const [],
        );
        return nextState.stock.isEmpty
            ? _finishByDeadwood(nextState, TongitsWinType.stockExhausted)
            : nextState;
      case TongitsCallDraw():
        final responders = [
          for (var offset = 1; offset < playerIds.length; offset++)
            playerIds[(playerIds.indexOf(actor) + offset) % playerIds.length],
        ];
        return _copy(
          state,
          actorId: responders.first,
          phase: TongitsTurnPhase.response,
          drawCaller: actor,
          drawResponders: responders,
          challengers: const [],
        );
      case TongitsDrawResponse(:final challenge):
        final challengers = [
          ...state.challengers,
          if (challenge) actor,
        ];
        final remaining = state.drawResponders.skip(1).toList();
        if (remaining.isNotEmpty) {
          return _copy(
            state,
            actorId: remaining.first,
            drawResponders: remaining,
            challengers: challengers,
          );
        }
        final caller = state.drawCaller!;
        final winner = _drawWinner(state, caller, challengers);
        return _finish(
          _copy(
            state,
            drawResponders: const [],
            challengers: challengers,
          ),
          winner,
          TongitsWinType.drawCall,
        );
    }
  }

  List<List<Card>> _validMelds(List<Card> hand) {
    final result = <List<Card>>[];
    for (var mask = 1; mask < (1 << hand.length); mask++) {
      if (mask.bitLength < 3) continue;
      final cards = [
        for (var index = 0; index < hand.length; index++)
          if (mask & (1 << index) != 0) hand[index],
      ];
      if (TongitsRules.validSet(cards) || TongitsRules.validRun(cards)) {
        result.add(cards);
      }
    }
    return result;
  }

  List<List<Card>> _meldsUsingDiscard(List<Card> hand, Card discard) {
    final result = <List<Card>>[];
    final all = [...hand, discard];
    for (var mask = 1; mask < (1 << all.length); mask++) {
      if (mask.bitLength < 3 || mask & (1 << (all.length - 1)) == 0) continue;
      final cards = [
        for (var index = 0; index < all.length; index++)
          if (mask & (1 << index) != 0) all[index],
      ];
      if (TongitsRules.validSet(cards) || TongitsRules.validRun(cards)) {
        result.add(cards);
      }
    }
    return result;
  }

  bool _hasOwnedMeld(TongitsGameState state, String playerId) =>
      state.playersWithMeld.contains(playerId);

  String _nextPlayer(String playerId) =>
      playerIds[(playerIds.indexOf(playerId) + 1) % playerIds.length];

  String _drawWinner(
    TongitsGameState state,
    String caller,
    List<String> challengers,
  ) {
    if (challengers.isEmpty) return caller;
    final callerDeadwood = state.deadwoodFor(caller);
    final lowestChallenge = challengers
        .map((id) => (id: id, deadwood: state.deadwoodFor(id)))
        .reduce((a, b) => a.deadwood <= b.deadwood ? a : b);
    return lowestChallenge.deadwood <= callerDeadwood
        ? lowestChallenge.id
        : caller;
  }

  TongitsGameState _finishIfOut(TongitsGameState state, String playerId) =>
      state.hands[playerId]!.isEmpty
          ? _finish(state, playerId, TongitsWinType.tongits)
          : state;

  TongitsGameState _finishByDeadwood(
    TongitsGameState state,
    TongitsWinType type,
  ) {
    var winner = playerIds.first;
    for (final id in playerIds.skip(1)) {
      if (state.deadwoodFor(id) < state.deadwoodFor(winner)) winner = id;
    }
    return _finish(state, winner, type);
  }

  TongitsGameState _finish(
    TongitsGameState state,
    String winner,
    TongitsWinType type,
  ) {
    final deadwood = {
      for (final id in playerIds) id: state.deadwoodFor(id),
    };
    final changes = {for (final id in playerIds) id: 0};
    var totalPaid = 0;
    for (final loser in playerIds.where((id) => id != winner)) {
      final burned = !_hasOwnedMeld(state, loser);
      final amount = config.ante +
          (type == TongitsWinType.tongits
              ? config.tongitsBonus * config.ante
              : 0) +
          (_hasOwnedMeld(state, winner)
              ? 0
              : config.hiddenHandBonus * config.ante) +
          (burned ? config.burntBonus * config.ante : 0);
      changes[loser] = -amount;
      totalPaid += amount;
    }
    changes[winner] = totalPaid;
    return _copy(
      state,
      actorId: null,
      phase: TongitsTurnPhase.finished,
      result: TongitsResult(
        winnerId: winner,
        type: type,
        deadwood: deadwood,
        pointChanges: changes,
      ),
    );
  }

  static bool _containsAction(List<TongitsAction> legal, TongitsAction action) {
    if (action is TongitsDrawResponse) {
      return legal.any(
        (candidate) =>
            candidate is TongitsDrawResponse &&
            candidate.challenge == action.challenge,
      );
    }
    if (action is TongitsDiscard) {
      return legal.any(
        (candidate) =>
            candidate is TongitsDiscard && candidate.card == action.card,
      );
    }
    if (action is TongitsSapaw) {
      return legal.any(
        (candidate) =>
            candidate is TongitsSapaw &&
            candidate.card == action.card &&
            candidate.meldIndex == action.meldIndex,
      );
    }
    if (action is TongitsLayMeld || action is TongitsTakeDiscardMeld) {
      final cards = action is TongitsLayMeld
          ? action.cards
          : (action as TongitsTakeDiscardMeld).meld;
      return legal.any((candidate) {
        final other = candidate is TongitsLayMeld
            ? candidate.cards
            : candidate is TongitsTakeDiscardMeld
                ? candidate.meld
                : null;
        if (other == null || other.length != cards.length) return false;
        return other.toSet().containsAll(cards) &&
            cards.toSet().containsAll(other);
      });
    }
    return legal
        .any((candidate) => candidate.runtimeType == action.runtimeType);
  }

  static List<Card> _removeCards(List<Card> hand, List<Card> cards) {
    final remaining = List<Card>.of(hand);
    for (final card in cards) {
      final index = remaining.indexOf(card);
      if (index < 0) throw ArgumentError('Card $card is not in the hand');
      remaining.removeAt(index);
    }
    return List.unmodifiable(remaining);
  }

  TongitsGameState _copy(
    TongitsGameState state, {
    Map<String, List<Card>>? hands,
    List<Card>? stock,
    List<Card>? discardPile,
    List<TongitsMeld>? melds,
    Set<String>? playersWithMeld,
    String? actorId,
    bool clearActor = false,
    TongitsTurnPhase? phase,
    String? drawCaller,
    bool clearDrawCaller = false,
    List<String>? drawResponders,
    List<String>? challengers,
    TongitsResult? result,
  }) =>
      TongitsGameState(
        playerIds: state.playerIds,
        hands: {
          for (final entry in (hands ?? state.hands).entries)
            entry.key: List.unmodifiable(entry.value),
        },
        stock: List.unmodifiable(stock ?? state.stock),
        discardPile: List.unmodifiable(discardPile ?? state.discardPile),
        melds: List.unmodifiable(melds ?? state.melds),
        playersWithMeld:
            Set.unmodifiable(playersWithMeld ?? state.playersWithMeld),
        dealerIndex: state.dealerIndex,
        actorId: clearActor ? null : actorId ?? state.actorId,
        phase: phase ?? state.phase,
        drawCaller: clearDrawCaller ? null : drawCaller ?? state.drawCaller,
        drawResponders:
            List.unmodifiable(drawResponders ?? state.drawResponders),
        challengers: List.unmodifiable(challengers ?? state.challengers),
        result: result ?? state.result,
        config: state.config,
      );
}
