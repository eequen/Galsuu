import '../cards.dart';
import '../evaluators.dart';

enum PusoyNatural {
  cleanDragon,
  dragon,
  twelveRoyalties,
  threeStraightFlushes,
  fourTrips,
  allOneColor,
  sixPairs,
  threeFlushes,
  threeStraights,
  allBig,
  allSmall,
}

class PusoyArrangement {
  final List<Card> back;
  final List<Card> middle;
  final List<Card> front;

  const PusoyArrangement({
    required this.back,
    required this.middle,
    required this.front,
  });

  bool get isFoul {
    if (back.length != 5 || middle.length != 5 || front.length != 3) {
      return true;
    }
    final backResult = const Evaluator5().evaluate(back);
    final middleResult = const Evaluator5().evaluate(middle);
    final frontResult = const Evaluator3().evaluate(front);
    return compareHand5(backResult, middleResult) < 0 ||
        _compareMiddleToFront(middleResult, frontResult) < 0;
  }

  HandResult3 get frontResult => const Evaluator3().evaluate(front);
  HandResult5 get backResult => const Evaluator5().evaluate(back);
  HandResult5 get middleResult => const Evaluator5().evaluate(middle);

  static int _compareMiddleToFront(HandResult5 middle, HandResult3 front) {
    final middleCategory = switch (middle.rank) {
      HandRank5.highCard => 0,
      HandRank5.pair => 1,
      HandRank5.twoPair => 2,
      HandRank5.trio => 3,
      HandRank5.straight => 4,
      HandRank5.flush => 5,
      HandRank5.fullHouse => 6,
      HandRank5.quads => 7,
      HandRank5.straightFlush => 8,
    };
    final frontCategory = switch (front.rank) {
      HandRank3.highCard => 0,
      HandRank3.pair => 1,
      HandRank3.trio => 3,
    };
    final category = middleCategory.compareTo(frontCategory);
    if (category != 0) return category;
    final middleCards = middle.comparisonCards;
    final frontCards = front.comparisonCards;
    for (var i = 0; i < middleCards.length && i < frontCards.length; i++) {
      final value =
          middleCards[i].rank.highValue.compareTo(frontCards[i].rank.highValue);
      if (value != 0) return value;
    }
    if (middleCards.isEmpty || frontCards.isEmpty) return 0;
    return middleCards.first.suit.tiebreakOrder
        .compareTo(frontCards.first.suit.tiebreakOrder);
  }
}

class PusoyScoring {
  static int scorePair(PusoyArrangement a, PusoyArrangement b) {
    if (a.isFoul && b.isFoul) return 0;
    if (a.isFoul) return -6;
    if (b.isFoul) return 6;

    var points = 0;
    final back = compareHand5(a.backResult, b.backResult);
    final middle = compareHand5(a.middleResult, b.middleResult);
    final front = compareHand3(a.frontResult, b.frontResult);
    points += back > 0
        ? 1
        : back < 0
            ? -1
            : 0;
    points += middle > 0
        ? 1
        : middle < 0
            ? -1
            : 0;
    points += front > 0
        ? 1
        : front < 0
            ? -1
            : 0;
    if (back > 0 && middle > 0 && front > 0) points = 6;
    if (back < 0 && middle < 0 && front < 0) points = -6;
    return points;
  }
}

class PusoyNaturalDetector {
  static const PusoyNaturalConfig points = PusoyNaturalConfig();

  static PusoyNaturalValue? detector(List<Card> cards) {
    if (cards.length != 13) {
      throw ArgumentError('A Pusoy natural requires exactly 13 cards');
    }
    if (cards.map((card) => card.index).toSet().length != cards.length) {
      throw ArgumentError('A Pusoy natural cannot contain duplicate cards');
    }
    if (_isCleanDragon(cards)) {
      return PusoyNaturalValue(PusoyNatural.cleanDragon, 36);
    }
    if (_isDragon(cards)) return PusoyNaturalValue(PusoyNatural.dragon, 13);
    if (_royaltyCount(cards) >= 12) {
      return const PusoyNaturalValue(PusoyNatural.twelveRoyalties, 10);
    }
    if (_hasThreeStraightFlushes(cards)) {
      return const PusoyNaturalValue(PusoyNatural.threeStraightFlushes, 8);
    }
    if (_countTrips(cards) >= 4) {
      return const PusoyNaturalValue(PusoyNatural.fourTrips, 6);
    }
    if (cards.every((c) => c.suit.isRed) || cards.every((c) => !c.suit.isRed)) {
      return const PusoyNaturalValue(PusoyNatural.allOneColor, 6);
    }
    if (_countPairs(cards) >= 6) {
      return const PusoyNaturalValue(PusoyNatural.sixPairs, 4);
    }
    if (_hasThreeFlushes(cards)) {
      return const PusoyNaturalValue(PusoyNatural.threeFlushes, 4);
    }
    if (_hasThreeStraights(cards)) {
      return const PusoyNaturalValue(PusoyNatural.threeStraights, 4);
    }
    if (cards.every((c) => c.rank.highValue >= 8)) {
      return const PusoyNaturalValue(PusoyNatural.allBig, 3);
    }
    if (cards.every((c) => c.rank.highValue <= 7)) {
      return const PusoyNaturalValue(PusoyNatural.allSmall, 3);
    }
    return null;
  }

  static bool _isDragon(List<Card> cards) {
    final ranks = cards.map((c) => c.rank).toSet();
    return ranks.length == 13;
  }

  static bool _isCleanDragon(List<Card> cards) {
    return _isDragon(cards) && cards.every((c) => c.suit == cards.first.suit);
  }

  static int _royaltyCount(List<Card> cards) => cards
      .where((c) =>
          c.rank == Rank.jack ||
          c.rank == Rank.queen ||
          c.rank == Rank.king ||
          c.rank == Rank.ace)
      .length;

  static int _countPairs(List<Card> cards) {
    final counts = <Rank, int>{};
    for (final card in cards) {
      counts[card.rank] = (counts[card.rank] ?? 0) + 1;
    }
    return counts.values.where((count) => count >= 2).length;
  }

  static int _countTrips(List<Card> cards) {
    final counts = <Rank, int>{};
    for (final card in cards) {
      counts[card.rank] = (counts[card.rank] ?? 0) + 1;
    }
    return counts.values.where((count) => count >= 3).length;
  }

  static bool _hasThreeFlushes(List<Card> cards) {
    final actualCounts = {
      for (final suit in Suit.values)
        suit: cards.where((card) => card.suit == suit).length,
    };
    for (final backSuit in Suit.values) {
      for (final middleSuit in Suit.values) {
        for (final frontSuit in Suit.values) {
          final requiredCounts = {
            for (final suit in Suit.values)
              suit: (backSuit == suit ? 5 : 0) +
                  (middleSuit == suit ? 5 : 0) +
                  (frontSuit == suit ? 3 : 0),
          };
          if (Suit.values.every(
            (suit) => actualCounts[suit] == requiredCounts[suit],
          )) {
            return true;
          }
        }
      }
    }
    return false;
  }

  static bool _hasThreeStraights(List<Card> cards) {
    final groups = _fiveCardGroups(
        cards,
        (result) =>
            result.rank == HandRank5.straight ||
            result.rank == HandRank5.straightFlush);
    return _hasTwoFiveCardGroupsAndRun(cards, groups, sameSuit: false);
  }

  static bool _hasThreeStraightFlushes(List<Card> cards) {
    final groups = _fiveCardGroups(
      cards,
      (result) => result.rank == HandRank5.straightFlush,
    );
    return _hasTwoFiveCardGroupsAndRun(cards, groups, sameSuit: true);
  }

  static List<List<Card>> _fiveCardGroups(
    List<Card> cards,
    bool Function(HandResult5) predicate,
  ) {
    final groups = <List<Card>>[];
    final selected = <Card>[];
    void visit(int start) {
      if (selected.length == 5) {
        final group = List<Card>.of(selected);
        if (predicate(const Evaluator5().evaluate(group))) groups.add(group);
        return;
      }
      for (var index = start; index < cards.length; index++) {
        selected.add(cards[index]);
        visit(index + 1);
        selected.removeLast();
      }
    }

    visit(0);
    return groups;
  }

  static bool _hasTwoFiveCardGroupsAndRun(
    List<Card> cards,
    List<List<Card>> groups, {
    required bool sameSuit,
  }) {
    for (var first = 0; first < groups.length; first++) {
      for (var second = first + 1; second < groups.length; second++) {
        final used = {...groups[first], ...groups[second]};
        if (used.length != 10) continue;
        final remaining = cards.where((card) => !used.contains(card)).toList();
        if (_isThreeCardRun(remaining, sameSuit: sameSuit)) return true;
      }
    }
    return false;
  }

  static bool _isThreeCardRun(
    List<Card> cards, {
    required bool sameSuit,
  }) {
    if (cards.length != 3 ||
        (sameSuit && cards.any((card) => card.suit != cards.first.suit))) {
      return false;
    }
    final values = cards
        .map((card) => card.rank == Rank.ace ? 1 : card.rank.highValue)
        .toSet()
        .toList()
      ..sort();
    return values.length == 3 &&
        values[1] == values[0] + 1 &&
        values[2] == values[1] + 1;
  }
}

class PusoyNaturalValue {
  final PusoyNatural type;
  final int points;
  const PusoyNaturalValue(this.type, this.points);

  @override
  bool operator ==(Object other) =>
      other is PusoyNaturalValue &&
      other.type == type &&
      other.points == points;

  @override
  int get hashCode => Object.hash(type, points);

  @override
  String toString() => '$type ($points)';
}

class PusoyNaturalConfig {
  const PusoyNaturalConfig();
}

class PusoyMatch {
  static int bankerIndex(int selectedSeat, int roundIndex) =>
      (selectedSeat + roundIndex) % 4;
}
