import 'dart:math';

import '../cards.dart';

enum TongitsDrawResult { callerWins, challengerWins }

class TongitsRules {
  static bool validSet(List<Card> cards) {
    return cards.length >= 3 &&
        cards.length <= 4 &&
        cards.every((card) => card.rank == cards.first.rank);
  }

  static bool validRun(List<Card> cards) {
    if (cards.length < 3) return false;
    if (!cards.every((card) => card.suit == cards.first.suit)) return false;
    final values = cards.map(_runValue).toSet().toList()..sort();
    if (values.length != cards.length) return false;
    for (var i = 1; i < values.length; i++) {
      if (values[i] != values[i - 1] + 1) return false;
    }
    return values.first >= 1 && values.last <= 13;
  }

  static int _runValue(Card card) =>
      card.rank == Rank.ace ? 1 : card.rank.highValue;

  static bool canSapaw(Card card, List<Card> meld) {
    if (validSet(meld)) {
      return card.rank == meld.first.rank && meld.length < 4;
    }
    if (validRun(meld)) {
      final meldValues = meld.map(_runValue).toList()..sort();
      if (card.suit != meld.first.suit) return false;
      final value = _runValue(card);
      return value == meldValues.first - 1 || value == meldValues.last + 1;
    }
    return false;
  }

  static bool canTakeDiscard(List<Card> hand, Card discard) {
    final withDiscard = [...hand, discard];
    for (var mask = 1; mask < (1 << withDiscard.length); mask++) {
      if (mask.bitLength < 3) continue;
      final selected = <Card>[];
      for (var i = 0; i < withDiscard.length; i++) {
        if (mask & (1 << i) != 0) selected.add(withDiscard[i]);
      }
      if (selected.contains(discard) &&
          (validSet(selected) || validRun(selected))) {
        return true;
      }
    }
    return false;
  }

  static int deadwoodCount(List<Card> cards) => cards.fold(0, (total, card) {
        if (card.rank == Rank.ace) return total + 1;
        if (card.rank.highValue >= 10) return total + 10;
        return total + card.rank.highValue;
      });

  static TongitsDrawResult resolveDraw(
    int callerDeadwood,
    int challengerDeadwood, {
    required bool challenge,
  }) {
    if (!challenge) return TongitsDrawResult.callerWins;
    if (challengerDeadwood <= callerDeadwood) {
      return TongitsDrawResult.challengerWins;
    }
    return TongitsDrawResult.callerWins;
  }
}

class TongitsState {
  final List<String> playerIds;
  final Map<String, List<Card>> hands;
  final List<Card> stock;
  final int dealerIndex;
  final int actorIndex;
  final List<Card> discardPile;

  const TongitsState({
    required this.playerIds,
    required this.hands,
    required this.stock,
    required this.dealerIndex,
    required this.actorIndex,
    required this.discardPile,
  });
}

class TongitsEngine {
  final List<String> playerIds;
  final int? seed;

  TongitsEngine({
    required this.playerIds,
    this.seed,
  }) {
    if (playerIds.length != 3) {
      throw ArgumentError('Tongits requires exactly 3 players');
    }
  }

  TongitsState newGame() {
    final deck = Deck.newDeck()
        .shuffle(random: seed == null ? null : Random(seed!));
    var remaining = deck;
    final hands = <String, List<Card>>{};
    final dealer = 0;
    for (var i = 0; i < playerIds.length; i++) {
      final count = i == dealer ? 13 : 12;
      final deal = remaining.deal(count);
      hands[playerIds[i]] = deal.dealt;
      remaining = deal.remaining;
    }
    return TongitsState(
      playerIds: List.unmodifiable(playerIds),
      hands: Map.unmodifiable(hands),
      stock: List.unmodifiable(remaining.cards),
      dealerIndex: dealer,
      actorIndex: dealer,
      discardPile: const [],
    );
  }
}
