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

  /// Returns a non-overlapping set of valid melds covering the most cards.
  /// When coverage ties, prefer melds that remove more deadwood points.
  static List<List<Card>> suggestMelds(List<Card> hand) {
    if (hand.length < 3) return const [];

    final candidates = <int>{};
    void addCandidate(Iterable<int> indexes) {
      var mask = 0;
      final meld = <Card>[];
      for (final index in indexes) {
        mask |= 1 << index;
        meld.add(hand[index]);
      }
      if (validSet(meld) || validRun(meld)) candidates.add(mask);
    }

    for (final rank in Rank.values) {
      final indexes = [
        for (var index = 0; index < hand.length; index++)
          if (hand[index].rank == rank) index,
      ];
      for (var first = 0; first < indexes.length; first++) {
        for (var second = first + 1; second < indexes.length; second++) {
          for (var third = second + 1; third < indexes.length; third++) {
            addCandidate([indexes[first], indexes[second], indexes[third]]);
          }
        }
      }
      if (indexes.length == 4) addCandidate(indexes);
    }

    for (final suit in Suit.values) {
      final indexByValue = <int, int>{
        for (var index = 0; index < hand.length; index++)
          if (hand[index].suit == suit) _runValue(hand[index]): index,
      };
      for (var start = 1; start <= 13; start++) {
        var mask = 0;
        final meld = <Card>[];
        for (var value = start; value <= 13; value++) {
          final index = indexByValue[value];
          if (index == null) break;
          mask |= 1 << index;
          meld.add(hand[index]);
          if (meld.length >= 3 && (validRun(meld) || validSet(meld))) {
            candidates.add(mask);
          }
        }
      }
    }

    final candidatesByCard = List.generate(hand.length, (_) => <int>[]);
    for (final mask in candidates) {
      for (var index = 0; index < hand.length; index++) {
        if (mask & (1 << index) != 0) candidatesByCard[index].add(mask);
      }
    }

    int countCards(int mask) {
      var count = 0;
      while (mask != 0) {
        mask &= mask - 1;
        count++;
      }
      return count;
    }

    int deadwoodValue(int mask) {
      var value = 0;
      for (var index = 0; index < hand.length; index++) {
        if (mask & (1 << index) != 0) {
          value += deadwoodCount([hand[index]]);
        }
      }
      return value;
    }

    final memo = <int, _MeldChoice>{
      0: const _MeldChoice(coveredCards: 0, deadwoodValue: 0, masks: []),
    };
    late _MeldChoice Function(int remaining) choose;
    choose = (remaining) {
      final cached = memo[remaining];
      if (cached != null) return cached;

      var firstIndex = 0;
      while (remaining & (1 << firstIndex) == 0) {
        firstIndex++;
      }
      final firstBit = 1 << firstIndex;
      var best = choose(remaining ^ firstBit);
      for (final mask in candidatesByCard[firstIndex]) {
        if (mask & remaining != mask) continue;
        final rest = choose(remaining ^ mask);
        final candidate = _MeldChoice(
          coveredCards: rest.coveredCards + countCards(mask),
          deadwoodValue: rest.deadwoodValue + deadwoodValue(mask),
          masks: [...rest.masks, mask],
        );
        if (candidate.coveredCards > best.coveredCards ||
            (candidate.coveredCards == best.coveredCards &&
                candidate.deadwoodValue > best.deadwoodValue)) {
          best = candidate;
        }
      }
      memo[remaining] = best;
      return best;
    };

    final allCards = (1 << hand.length) - 1;
    final suggestions = [
      for (final mask in choose(allCards).masks)
        [
          for (var index = 0; index < hand.length; index++)
            if (mask & (1 << index) != 0) hand[index],
        ],
    ];
    for (final meld in suggestions) {
      if (validRun(meld)) {
        meld.sort((a, b) => _runValue(a).compareTo(_runValue(b)));
      } else {
        meld.sort(_compareTongitsCards);
      }
    }
    suggestions.sort(_compareMelds);
    return List.unmodifiable([
      for (final meld in suggestions) List<Card>.unmodifiable(meld),
    ]);
  }

  /// Groups the chosen melds first, then sorts remaining deadwood by rank/suit.
  static List<Card> sortByMeldPotential(List<Card> hand) {
    final melds = suggestMelds(hand);
    final meldCards = melds.expand((meld) => meld).toSet();
    final deadwood = hand.where((card) => !meldCards.contains(card)).toList()
      ..sort(_compareTongitsCards);
    return List.unmodifiable([...melds.expand((meld) => meld), ...deadwood]);
  }

  static int _compareTongitsCards(Card a, Card b) {
    final rank = a.rank.lowValue.compareTo(b.rank.lowValue);
    if (rank != 0) return rank;
    return b.suit.tiebreakOrder.compareTo(a.suit.tiebreakOrder);
  }

  static int _compareMelds(List<Card> a, List<Card> b) {
    final rank = a.first.rank.lowValue.compareTo(b.first.rank.lowValue);
    if (rank != 0) return rank;
    final suit =
        b.first.suit.tiebreakOrder.compareTo(a.first.suit.tiebreakOrder);
    if (suit != 0) return suit;
    return b.length.compareTo(a.length);
  }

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

class _MeldChoice {
  const _MeldChoice({
    required this.coveredCards,
    required this.deadwoodValue,
    required this.masks,
  });

  final int coveredCards;
  final int deadwoodValue;
  final List<int> masks;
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
    final deck =
        Deck.newDeck().shuffle(random: seed == null ? null : Random(seed!));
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
