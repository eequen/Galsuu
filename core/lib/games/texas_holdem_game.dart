import 'dart:math';

import '../cards.dart';
import '../evaluators.dart';

enum TexasHoldemStreet { preFlop, flop, turn, river, showdown }

sealed class TexasHoldemAction {
  const TexasHoldemAction();
}

class TexasHoldemFold extends TexasHoldemAction {
  const TexasHoldemFold();
}

class TexasHoldemCheck extends TexasHoldemAction {
  const TexasHoldemCheck();
}

class TexasHoldemCall extends TexasHoldemAction {
  const TexasHoldemCall();
}

/// [total] is the player's total contribution on this street after raising.
class TexasHoldemRaise extends TexasHoldemAction {
  final int total;

  const TexasHoldemRaise(this.total);
}

class TexasHoldemAllIn extends TexasHoldemAction {
  const TexasHoldemAllIn();
}

class TexasHoldemConfig {
  final int smallBlind;
  final int bigBlind;

  const TexasHoldemConfig({required this.smallBlind, required this.bigBlind})
      : assert(smallBlind > 0),
        assert(bigBlind >= smallBlind);
}

class TexasHoldemPot {
  final int amount;
  final Set<String> eligible;

  const TexasHoldemPot(this.amount, this.eligible);
}

class TexasHoldemState {
  final List<String> playerIds;
  final List<String> activePlayerIds;
  final Map<String, int> stacks;
  final Map<String, int> contributions;
  final Map<String, int> streetContributions;
  final Map<String, List<Card>> holeCards;
  final int dealerIndex;
  final int smallBlindIndex;
  final int bigBlindIndex;
  final String? actorId;
  final TexasHoldemStreet street;
  final List<Card> communityCards;
  final List<Card> deck;
  final Set<String> folded;
  final Set<String> allIn;
  final Set<String> actedThisStreet;
  final int currentBet;
  final int lastRaiseSize;
  final Map<String, int> payouts;
  final Set<String> winners;
  final int handNumber;
  final int? seed;

  const TexasHoldemState({
    required this.playerIds,
    required this.activePlayerIds,
    required this.stacks,
    required this.contributions,
    required this.streetContributions,
    required this.holeCards,
    required this.dealerIndex,
    required this.smallBlindIndex,
    required this.bigBlindIndex,
    required this.actorId,
    required this.street,
    required this.communityCards,
    required this.deck,
    required this.folded,
    required this.allIn,
    required this.actedThisStreet,
    required this.currentBet,
    required this.lastRaiseSize,
    required this.payouts,
    required this.winners,
    required this.handNumber,
    required this.seed,
  });

  int get pot => isComplete ? 0 : contributions.values.fold(0, (a, b) => a + b);
  bool get isComplete => street == TexasHoldemStreet.showdown;
}

/// A complete no-limit Texas Hold'em hand state machine.
///
/// The returned state is immutable. Cards hidden from a player should only be
/// exposed by the UI for that player; the engine retains all hands for
/// showdown resolution.
class TexasHoldemGame {
  final List<String> playerIds;
  final Map<String, int> initialStacks;
  final TexasHoldemConfig config;
  final int? seed;

  TexasHoldemGame({
    required List<String> playerIds,
    required Map<String, int> initialStacks,
    required this.config,
    this.seed,
  })  : playerIds = List.unmodifiable(playerIds),
        initialStacks = Map.unmodifiable(initialStacks) {
    if (playerIds.length < 2 || playerIds.length > 9) {
      throw ArgumentError('Texas Holdem supports 2 to 9 players');
    }
    if (playerIds.toSet().length != playerIds.length) {
      throw ArgumentError('Player ids must be unique');
    }
    if (initialStacks.keys.toSet().length != playerIds.length ||
        !playerIds.every(initialStacks.containsKey)) {
      throw ArgumentError('A stack is required for every player');
    }
    if (initialStacks.values.any((stack) => stack < 0)) {
      throw ArgumentError('Stacks cannot be negative');
    }
    if (initialStacks.values.where((stack) => stack > 0).length < 2) {
      throw ArgumentError('At least two players need chips');
    }
  }

  TexasHoldemState newHand([TexasHoldemState? previous]) {
    if (previous != null && !previous.isComplete) {
      throw StateError('The previous hand is still in progress');
    }
    final stacks = Map<String, int>.of(
      previous?.stacks ?? initialStacks,
    );
    final active = [
      for (final id in playerIds)
        if ((stacks[id] ?? 0) > 0) id,
    ];
    if (active.length < 2) {
      throw StateError('Fewer than two players have chips');
    }

    final previousDealer = previous?.dealerIndex ?? (playerIds.length - 1);
    final dealer = _nextWithChips(previousDealer, active);
    final smallBlind =
        active.length == 2 ? dealer : _nextWithChips(dealer, active);
    final bigBlind = _nextWithChips(smallBlind, active);
    final contributions = {for (final id in playerIds) id: 0};
    final streetContributions = {for (final id in playerIds) id: 0};
    final allIn = <String>{};

    void postBlind(int index, int amount) {
      final id = playerIds[index];
      final paid = min(amount, stacks[id]!);
      stacks[id] = stacks[id]! - paid;
      contributions[id] = paid;
      streetContributions[id] = paid;
      if (stacks[id] == 0) allIn.add(id);
    }

    postBlind(smallBlind, config.smallBlind);
    postBlind(bigBlind, config.bigBlind);

    var deck = Deck.newDeck().shuffle(
      random: seed == null
          ? Random.secure()
          : Random(seed! + (previous?.handNumber ?? 0) + 1),
    );
    final hands = <String, List<Card>>{for (final id in active) id: []};
    for (var pass = 0; pass < 2; pass++) {
      for (final id in _clockwiseFrom(dealer, active)) {
        final deal = deck.dealOne();
        hands[id]!.add(deal.card);
        deck = deal.remaining;
      }
    }

    final firstActor =
        _nextActionable(bigBlind, active, stacks, allIn, const {});
    final state = TexasHoldemState(
      playerIds: playerIds,
      activePlayerIds: List.unmodifiable(active),
      stacks: Map.unmodifiable(stacks),
      contributions: Map.unmodifiable(contributions),
      streetContributions: Map.unmodifiable(streetContributions),
      holeCards: {
        for (final entry in hands.entries)
          entry.key: List.unmodifiable(entry.value),
      },
      dealerIndex: dealer,
      smallBlindIndex: smallBlind,
      bigBlindIndex: bigBlind,
      actorId: firstActor,
      street: TexasHoldemStreet.preFlop,
      communityCards: const [],
      deck: deck.cards,
      folded: const {},
      allIn: Set.unmodifiable(allIn),
      actedThisStreet: const {},
      currentBet: max(
        streetContributions[playerIds[smallBlind]]!,
        streetContributions[playerIds[bigBlind]]!,
      ),
      lastRaiseSize: config.bigBlind,
      payouts: const {},
      winners: const {},
      handNumber: (previous?.handNumber ?? 0) + 1,
      seed: seed,
    );
    return _settleIfNoActions(state);
  }

  List<TexasHoldemAction> legalActions(TexasHoldemState state) {
    final actor = state.actorId;
    if (state.isComplete || actor == null) return const [];
    final stack = state.stacks[actor]!;
    final streetBet = state.streetContributions[actor]!;
    final toCall = max(0, state.currentBet - streetBet);
    final actions = <TexasHoldemAction>[const TexasHoldemFold()];
    if (toCall == 0) {
      actions.add(const TexasHoldemCheck());
    } else if (stack > 0) {
      actions.add(const TexasHoldemCall());
    }
    if (stack <= 0) return List.unmodifiable(actions);

    final maxTotal = streetBet + stack;
    if (maxTotal > state.currentBet) {
      actions.add(const TexasHoldemAllIn());
      final minimumTotal = state.currentBet + state.lastRaiseSize;
      if (maxTotal >= minimumTotal) {
        actions.add(TexasHoldemRaise(minimumTotal));
        if (maxTotal > minimumTotal) {
          actions.add(TexasHoldemRaise(maxTotal));
        }
      }
    } else if (toCall > 0 && stack <= toCall) {
      actions.add(const TexasHoldemAllIn());
    }
    return List.unmodifiable(actions);
  }

  TexasHoldemState apply(TexasHoldemState state, TexasHoldemAction action) {
    final actor = state.actorId;
    if (actor == null || state.isComplete) {
      throw StateError('There is no active player action');
    }
    final legal = legalActions(state);
    if (!_isLegalChoice(action, legal)) {
      throw ArgumentError('Illegal Holdem action: $action');
    }

    final stacks = Map<String, int>.of(state.stacks);
    final contributions = Map<String, int>.of(state.contributions);
    final streetContributions = Map<String, int>.of(state.streetContributions);
    final folded = Set<String>.of(state.folded);
    final allIn = Set<String>.of(state.allIn);
    var currentBet = state.currentBet;
    var lastRaiseSize = state.lastRaiseSize;
    var acted = Set<String>.of(state.actedThisStreet);

    final oldCurrentBet = currentBet;
    final streetBet = streetContributions[actor]!;
    final owed = max(0, currentBet - streetBet);
    int paid = 0;
    var raised = false;
    var fullRaise = false;

    if (action is TexasHoldemFold) {
      folded.add(actor);
    } else if (action is TexasHoldemCheck) {
      if (owed != 0) throw ArgumentError('Cannot check while facing a bet');
    } else if (action is TexasHoldemCall) {
      paid = min(owed, stacks[actor]!);
    } else if (action is TexasHoldemAllIn) {
      paid = stacks[actor]!;
      final allInTotal = streetBet + paid;
      if (allInTotal > currentBet) {
        currentBet = allInTotal;
        raised = true;
        final increment = currentBet - oldCurrentBet;
        fullRaise = increment >= lastRaiseSize;
        if (fullRaise) lastRaiseSize = increment;
      }
    } else if (action is TexasHoldemRaise) {
      final target = action.total;
      final maxTotal = streetBet + stacks[actor]!;
      final minimumTotal = currentBet + lastRaiseSize;
      if (target <= currentBet ||
          target > maxTotal ||
          (target < minimumTotal && target != maxTotal)) {
        throw ArgumentError('Raise is outside legal limits');
      }
      paid = target - streetBet;
      currentBet = target;
      raised = true;
      final increment = currentBet - oldCurrentBet;
      fullRaise = increment >= lastRaiseSize;
      if (fullRaise) lastRaiseSize = increment;
    }

    if (paid > 0) {
      stacks[actor] = stacks[actor]! - paid;
      contributions[actor] = contributions[actor]! + paid;
      streetContributions[actor] = streetContributions[actor]! + paid;
      if (stacks[actor] == 0) allIn.add(actor);
    }

    if (raised && fullRaise) {
      acted = {actor};
    } else {
      acted.add(actor);
    }

    final next = _copy(
      state,
      stacks: stacks,
      contributions: contributions,
      streetContributions: streetContributions,
      folded: folded,
      allIn: allIn,
      actedThisStreet: acted,
      currentBet: currentBet,
      lastRaiseSize: lastRaiseSize,
      actorId: _nextActionable(
        playerIds.indexOf(actor),
        state.activePlayerIds,
        stacks,
        allIn,
        folded,
        acted,
        currentBet,
        streetContributions,
      ),
    );
    return _settleIfNoActions(next);
  }

  static List<TexasHoldemPot> sidePots(
    Map<String, int> contributions, {
    Set<String> folded = const {},
  }) {
    final levels = contributions.values
        .where((value) => value > 0)
        .toSet()
        .toList()
      ..sort();
    final pots = <TexasHoldemPot>[];
    var previous = 0;
    for (final level in levels) {
      final contributors = contributions.entries
          .where((entry) => entry.value >= level)
          .map((entry) => entry.key)
          .toSet();
      final amount = (level - previous) * contributors.length;
      var eligible = contributors.difference(folded);
      if (eligible.isEmpty) {
        eligible = contributions.keys.toSet().difference(folded);
      }
      if (amount > 0 && eligible.isNotEmpty) {
        pots.add(TexasHoldemPot(amount, Set.unmodifiable(eligible)));
      }
      previous = level;
    }
    return List.unmodifiable(pots);
  }

  TexasHoldemState _settleIfNoActions(TexasHoldemState state) {
    if (state.isComplete) return state;
    final remaining = state.activePlayerIds
        .where((id) => !state.folded.contains(id))
        .toList();
    if (remaining.length == 1) {
      return _awardUncontested(state, remaining.single);
    }

    final actionable = remaining
        .where((id) => !state.allIn.contains(id) && state.stacks[id]! > 0)
        .toList();
    final roundComplete = actionable.every(
      (id) =>
          state.actedThisStreet.contains(id) &&
          state.streetContributions[id] == state.currentBet,
    );
    if (actionable.isEmpty || roundComplete) {
      if (state.street == TexasHoldemStreet.river) {
        return _showdown(state);
      }
      final advanced = _dealNextStreet(state);
      if (advanced.activePlayerIds
              .where((id) =>
                  !advanced.folded.contains(id) &&
                  !advanced.allIn.contains(id) &&
                  advanced.stacks[id]! > 0)
              .length <=
          1) {
        return _settleIfNoActions(advanced);
      }
      final actor = _nextActionable(
        advanced.dealerIndex,
        advanced.activePlayerIds,
        advanced.stacks,
        advanced.allIn,
        advanced.folded,
        const {},
        advanced.currentBet,
        advanced.streetContributions,
      );
      return _copy(advanced, actorId: actor);
    }
    return state;
  }

  TexasHoldemState _dealNextStreet(TexasHoldemState state) {
    var deck = List<Card>.of(state.deck);
    var community = List<Card>.of(state.communityCards);
    final nextStreet = switch (state.street) {
      TexasHoldemStreet.preFlop => TexasHoldemStreet.flop,
      TexasHoldemStreet.flop => TexasHoldemStreet.turn,
      TexasHoldemStreet.turn => TexasHoldemStreet.river,
      TexasHoldemStreet.river ||
      TexasHoldemStreet.showdown =>
        TexasHoldemStreet.showdown,
    };
    if (nextStreet == TexasHoldemStreet.flop) {
      deck.removeAt(0);
      community.addAll(deck.take(3));
      deck = deck.skip(3).toList();
    } else if (nextStreet == TexasHoldemStreet.turn ||
        nextStreet == TexasHoldemStreet.river) {
      deck.removeAt(0);
      community.add(deck.removeAt(0));
    }
    return _copy(
      state,
      street: nextStreet,
      communityCards: community,
      deck: deck,
      streetContributions: {for (final id in playerIds) id: 0},
      currentBet: 0,
      lastRaiseSize: config.bigBlind,
      actedThisStreet: const {},
      actorId: null,
    );
  }

  TexasHoldemState _showdown(TexasHoldemState state) {
    if (state.communityCards.length != 5) {
      throw StateError('Showdown requires five community cards');
    }
    final payouts = <String, int>{for (final id in playerIds) id: 0};
    final winners = <String>{};
    final pots = sidePots(state.contributions, folded: state.folded);
    for (final pot in pots) {
      final eligible = pot.eligible.toList();
      var best = HoldemEvaluator.evaluate([
        ...state.holeCards[eligible.first]!,
        ...state.communityCards,
      ]);
      var winning = <String>[eligible.first];
      for (final id in eligible.skip(1)) {
        final hand = HoldemEvaluator.evaluate([
          ...state.holeCards[id]!,
          ...state.communityCards,
        ]);
        final comparison = compareHand5(hand, best);
        if (comparison > 0) {
          best = hand;
          winning = [id];
        } else if (comparison == 0) {
          winning.add(id);
        }
      }
      winners.addAll(winning);
      final split = pot.amount ~/ winning.length;
      var remainder = pot.amount % winning.length;
      for (final id in _clockwiseFrom(state.dealerIndex, winning)) {
        payouts[id] = payouts[id]! + split + (remainder > 0 ? 1 : 0);
        if (remainder > 0) remainder--;
      }
    }
    final stacks = Map<String, int>.of(state.stacks);
    for (final entry in payouts.entries) {
      stacks[entry.key] = stacks[entry.key]! + entry.value;
    }
    return _copy(
      state,
      stacks: stacks,
      street: TexasHoldemStreet.showdown,
      actorId: null,
      payouts: payouts,
      winners: winners,
    );
  }

  TexasHoldemState _awardUncontested(TexasHoldemState state, String winner) {
    final amount = state.pot;
    final stacks = Map<String, int>.of(state.stacks)
      ..[winner] = state.stacks[winner]! + amount;
    return _copy(
      state,
      stacks: stacks,
      street: TexasHoldemStreet.showdown,
      actorId: null,
      payouts: {for (final id in playerIds) id: id == winner ? amount : 0},
      winners: {winner},
    );
  }

  int _nextWithChips(int afterIndex, List<String> active) {
    for (var offset = 1; offset <= playerIds.length; offset++) {
      final index = (afterIndex + offset) % playerIds.length;
      if (active.contains(playerIds[index])) return index;
    }
    throw StateError('No active player seat');
  }

  List<String> _clockwiseFrom(int index, List<String> included) => [
        for (var offset = 1; offset <= playerIds.length; offset++)
          if (included.contains(playerIds[(index + offset) % playerIds.length]))
            playerIds[(index + offset) % playerIds.length],
      ];

  String? _nextActionable(
    int afterIndex,
    List<String> active,
    Map<String, int> stacks,
    Set<String> allIn,
    Set<String> folded, [
    Set<String> acted = const {},
    int? currentBet,
    Map<String, int>? streetContributions,
  ]) {
    for (var offset = 1; offset <= playerIds.length; offset++) {
      final id = playerIds[(afterIndex + offset) % playerIds.length];
      if (!active.contains(id) ||
          folded.contains(id) ||
          allIn.contains(id) ||
          stacks[id] == 0) {
        continue;
      }
      if (!acted.contains(id) ||
          (currentBet != null &&
              streetContributions != null &&
              streetContributions[id] != currentBet)) {
        return id;
      }
    }
    return null;
  }

  static bool _isLegalChoice(
    TexasHoldemAction action,
    List<TexasHoldemAction> legal,
  ) {
    if (action is TexasHoldemRaise) {
      return legal.any(
        (candidate) =>
            candidate is TexasHoldemRaise && candidate.total == action.total,
      );
    }
    return legal
        .any((candidate) => candidate.runtimeType == action.runtimeType);
  }

  TexasHoldemState _copy(
    TexasHoldemState state, {
    Map<String, int>? stacks,
    Map<String, int>? contributions,
    Map<String, int>? streetContributions,
    Map<String, List<Card>>? holeCards,
    String? actorId,
    bool clearActor = false,
    TexasHoldemStreet? street,
    List<Card>? communityCards,
    List<Card>? deck,
    Set<String>? folded,
    Set<String>? allIn,
    Set<String>? actedThisStreet,
    int? currentBet,
    int? lastRaiseSize,
    Map<String, int>? payouts,
    Set<String>? winners,
  }) =>
      TexasHoldemState(
        playerIds: state.playerIds,
        activePlayerIds: state.activePlayerIds,
        stacks: Map.unmodifiable(stacks ?? state.stacks),
        contributions: Map.unmodifiable(contributions ?? state.contributions),
        streetContributions:
            Map.unmodifiable(streetContributions ?? state.streetContributions),
        holeCards: holeCards == null
            ? state.holeCards
            : {
                for (final entry in holeCards.entries)
                  entry.key: List.unmodifiable(entry.value),
              },
        dealerIndex: state.dealerIndex,
        smallBlindIndex: state.smallBlindIndex,
        bigBlindIndex: state.bigBlindIndex,
        actorId: clearActor ? null : actorId ?? state.actorId,
        street: street ?? state.street,
        communityCards:
            List.unmodifiable(communityCards ?? state.communityCards),
        deck: List.unmodifiable(deck ?? state.deck),
        folded: Set.unmodifiable(folded ?? state.folded),
        allIn: Set.unmodifiable(allIn ?? state.allIn),
        actedThisStreet:
            Set.unmodifiable(actedThisStreet ?? state.actedThisStreet),
        currentBet: currentBet ?? state.currentBet,
        lastRaiseSize: lastRaiseSize ?? state.lastRaiseSize,
        payouts: Map.unmodifiable(payouts ?? state.payouts),
        winners: Set.unmodifiable(winners ?? state.winners),
        handNumber: state.handNumber,
        seed: state.seed,
      );
}
