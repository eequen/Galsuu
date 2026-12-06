import 'dart:math';

import '../cards.dart';

enum HoldemStage { preFlop, flop, turn, river, showdown }

class HoldemConfig {
  final int smallBlind;
  final int bigBlind;
  final int minimumRaise;

  const HoldemConfig({
    required this.smallBlind,
    required this.bigBlind,
    int? minimumRaise,
  }) : minimumRaise = minimumRaise ?? bigBlind;

  HoldemConfig.withRaise({
    required this.smallBlind,
    required this.bigBlind,
    required this.minimumRaise,
  });
}

class HoldemSidePot {
  final int amount;
  final Set<String> eligible;

  const HoldemSidePot(this.amount, this.eligible);

  static List<HoldemSidePot> calculate(
    Map<String, int> contributions, {
    required Map<String, Set<String>> eligibleByContribution,
  }) {
    final levels = contributions.values.where((v) => v > 0).toSet().toList()
      ..sort();
    final pots = <HoldemSidePot>[];
    var previous = 0;
    for (final level in levels) {
      final increment = level - previous;
      var amount = 0;
      final eligible = <String>{};
      for (final entry in contributions.entries) {
        if (entry.value >= level) {
          amount += increment;
          eligible.addAll(eligibleByContribution[level.toString()] ?? const {});
        }
      }
      if (amount > 0) {
        pots.add(HoldemSidePot(amount, eligible.isEmpty
            ? contributions.keys.where((id) => contributions[id]! >= level).toSet()
            : eligible));
      }
      previous = level;
    }
    return pots;
  }
}

class HoldemState {
  final List<String> playerIds;
  final Map<String, int> stacks;
  final Map<String, int> contributions;
  final Map<String, List<Card>> holeCards;
  final int dealerIndex;
  final int smallBlindIndex;
  final int bigBlindIndex;
  final int actorIndex;
  final HoldemStage stage;
  final List<Card> communityCards;
  final HoldemConfig config;

  const HoldemState({
    required this.playerIds,
    required this.stacks,
    required this.contributions,
    required this.holeCards,
    required this.dealerIndex,
    required this.smallBlindIndex,
    required this.bigBlindIndex,
    required this.actorIndex,
    required this.stage,
    required this.communityCards,
    required this.config,
  });
}

class HoldemEngine {
  final List<String> playerIds;
  final Map<String, int> initialStacks;
  final HoldemConfig config;
  final int? seed;

  HoldemEngine({
    required this.playerIds,
    required this.initialStacks,
    required this.config,
    this.seed,
  }) {
    if (playerIds.length < 2 || playerIds.length > 9) {
      throw ArgumentError('Texas Holdem supports 2 to 9 players');
    }
  }

  HoldemState newHand([HoldemState? previous]) {
    var dealer = previous == null ? 0 : (previous.dealerIndex + 1) % playerIds.length;
    if (previous != null) {
      for (final player in playerIds) {
        if (!previous.stacks.containsKey(player)) {
          throw ArgumentError('Unknown player: $player');
        }
      }
    }
    final stacks = previous == null
        ? Map<String, int>.of(initialStacks)
        : Map<String, int>.of(previous.stacks);

    final small = playerIds.length == 2
        ? dealer
        : (dealer + 1) % playerIds.length;
    final big = playerIds.length == 2
        ? (dealer + 1) % playerIds.length
        : (dealer + 2) % playerIds.length;

    final contributions = <String, int>{for (final id in playerIds) id: 0};
    final smallId = playerIds[small];
    final bigId = playerIds[big];
    final smallPaid = config.smallBlind.clamp(0, stacks[smallId]!).toInt();
    final bigPaid = config.bigBlind.clamp(0, stacks[bigId]!).toInt();
    stacks[smallId] = stacks[smallId]! - smallPaid;
    stacks[bigId] = stacks[bigId]! - bigPaid;
    contributions[smallId] = smallPaid;
    contributions[bigId] = bigPaid;

    final deck = Deck.newDeck().shuffle(random: seed == null ? null : Random(seed!));
    var remaining = deck;
    final holeCards = <String, List<Card>>{};
    for (var pass = 0; pass < 2; pass++) {
      for (final id in playerIds) {
        final deal = remaining.dealOne();
        holeCards.putIfAbsent(id, () => []).add(deal.card);
        remaining = deal.remaining;
      }
    }

    return HoldemState(
      playerIds: List.unmodifiable(playerIds),
      stacks: Map.unmodifiable(stacks),
      contributions: Map.unmodifiable(contributions),
      holeCards: Map.unmodifiable(holeCards),
      dealerIndex: dealer,
      smallBlindIndex: small,
      bigBlindIndex: big,
      actorIndex: playerIds.length == 2 ? small : (big + 1) % playerIds.length,
      stage: HoldemStage.preFlop,
      communityCards: const [],
      config: config,
    );
  }
}
