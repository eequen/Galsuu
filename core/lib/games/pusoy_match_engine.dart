import 'dart:math';

import '../cards.dart';
import 'pusoy_engine.dart';

enum PusoyRoundStatus { arranging, complete }

class PusoyMatchConfig {
  final int rounds;
  final int ante;

  const PusoyMatchConfig({this.rounds = 12, this.ante = 2})
      : assert(rounds > 0),
        assert(ante > 0);
}

class PusoyMatchState {
  final List<String> playerIds;
  final Map<String, List<Card>> hands;
  final Map<String, PusoyArrangement> arrangements;
  final Map<String, PusoyNaturalValue?> naturals;
  final Map<String, int> totalPoints;
  final Map<String, int> roundPoints;
  final int selectedSeat;
  final int roundNumber;
  final PusoyRoundStatus status;
  final bool matchComplete;
  final PusoyMatchConfig config;

  const PusoyMatchState({
    required this.playerIds,
    required this.hands,
    required this.arrangements,
    required this.naturals,
    required this.totalPoints,
    required this.roundPoints,
    required this.selectedSeat,
    required this.roundNumber,
    required this.status,
    required this.matchComplete,
    required this.config,
  });

  int get bankerIndex =>
      PusoyMatch.bankerIndex(selectedSeat, roundNumber - 1) % playerIds.length;
  String get bankerId => playerIds[bankerIndex];
  bool get roundComplete => status == PusoyRoundStatus.complete;
}

/// Four-seat, 12-round Pusoy match with arrangement validation and scoring.
class PusoyMatchEngine {
  final List<String> playerIds;
  final PusoyMatchConfig config;
  final int? seed;

  PusoyMatchEngine({
    required List<String> playerIds,
    required this.config,
    this.seed,
  }) : playerIds = List.unmodifiable(playerIds) {
    if (playerIds.length != 4 || playerIds.toSet().length != 4) {
      throw ArgumentError('Pusoy requires four unique player ids');
    }
  }

  PusoyMatchState newMatch({required int selectedSeat}) {
    if (selectedSeat < 0 || selectedSeat >= playerIds.length) {
      throw ArgumentError.value(selectedSeat, 'selectedSeat');
    }
    return _dealRound(
      selectedSeat: selectedSeat,
      roundNumber: 1,
      totalPoints: {for (final id in playerIds) id: 0},
    );
  }

  PusoyMatchState submitArrangement(
    PusoyMatchState state,
    String playerId,
    PusoyArrangement arrangement,
  ) {
    if (state.roundComplete || state.matchComplete) {
      throw StateError('This Pusoy round is already complete');
    }
    if (!playerIds.contains(playerId)) {
      throw ArgumentError.value(playerId, 'playerId');
    }
    if (state.naturals.values.any((natural) => natural != null)) {
      throw StateError('Naturals end the round before arrangement');
    }
    if (state.arrangements.containsKey(playerId)) {
      throw StateError('$playerId already submitted an arrangement');
    }
    if (!_usesExactlyCards(arrangement, state.hands[playerId]!)) {
      throw ArgumentError('Arrangement must use the player’s 13 cards once');
    }

    final arrangements = Map<String, PusoyArrangement>.of(state.arrangements)
      ..[playerId] = arrangement;
    if (arrangements.length == playerIds.length) {
      return _resolveArrangements(state, arrangements);
    }
    return _copy(state, arrangements: arrangements);
  }

  PusoyMatchState nextRound(PusoyMatchState state) {
    if (!state.roundComplete || state.matchComplete) {
      throw StateError('No next Pusoy round is available');
    }
    return _dealRound(
      selectedSeat: state.selectedSeat,
      roundNumber: state.roundNumber + 1,
      totalPoints: state.totalPoints,
    );
  }

  PusoyMatchState _dealRound({
    required int selectedSeat,
    required int roundNumber,
    required Map<String, int> totalPoints,
  }) {
    final deck = Deck.newDeck().shuffle(
      random: seed == null
          ? Random.secure()
          : Random(seed! + roundNumber + selectedSeat * config.rounds),
    );
    final hands = <String, List<Card>>{};
    var remaining = deck;
    for (final id in playerIds) {
      final deal = remaining.deal(13);
      hands[id] = deal.dealt;
      remaining = deal.remaining;
    }
    final naturals = {
      for (final id in playerIds) id: PusoyNaturalDetector.detector(hands[id]!),
    };
    final state = PusoyMatchState(
      playerIds: playerIds,
      hands: {
        for (final entry in hands.entries)
          entry.key: List.unmodifiable(entry.value),
      },
      arrangements: const {},
      naturals: Map.unmodifiable(naturals),
      totalPoints: Map.unmodifiable(totalPoints),
      roundPoints: {for (final id in playerIds) id: 0},
      selectedSeat: selectedSeat,
      roundNumber: roundNumber,
      status: PusoyRoundStatus.arranging,
      matchComplete: false,
      config: config,
    );
    if (naturals.values.any((natural) => natural != null)) {
      return _resolveNaturals(state);
    }
    return state;
  }

  PusoyMatchState _resolveNaturals(PusoyMatchState state) {
    final roundPoints = {for (final id in playerIds) id: 0};
    for (var i = 0; i < playerIds.length; i++) {
      for (var j = i + 1; j < playerIds.length; j++) {
        final firstId = playerIds[i];
        final secondId = playerIds[j];
        final first = state.naturals[firstId];
        final second = state.naturals[secondId];
        if (first == null && second == null) continue;
        if (first == null) {
          _transferNaturalPoints(
              roundPoints, secondId, firstId, second!.points);
        } else if (second == null) {
          _transferNaturalPoints(roundPoints, firstId, secondId, first.points);
        } else {
          final comparison = _compareNatural(
            first,
            state.hands[firstId]!,
            second,
            state.hands[secondId]!,
          );
          if (comparison > 0) {
            _transferNaturalPoints(
                roundPoints, firstId, secondId, first.points);
          } else if (comparison < 0) {
            _transferNaturalPoints(
                roundPoints, secondId, firstId, second.points);
          }
        }
      }
    }
    return _finishRound(state, roundPoints);
  }

  PusoyMatchState _resolveArrangements(
    PusoyMatchState state,
    Map<String, PusoyArrangement> arrangements,
  ) {
    final roundPoints = {for (final id in playerIds) id: 0};
    for (var i = 0; i < playerIds.length; i++) {
      for (var j = i + 1; j < playerIds.length; j++) {
        final firstId = playerIds[i];
        final secondId = playerIds[j];
        final points = PusoyScoring.scorePair(
          arrangements[firstId]!,
          arrangements[secondId]!,
        );
        roundPoints[firstId] = roundPoints[firstId]! + points;
        roundPoints[secondId] = roundPoints[secondId]! - points;
      }
    }
    return _finishRound(state, roundPoints, arrangements: arrangements);
  }

  PusoyMatchState _finishRound(
    PusoyMatchState state,
    Map<String, int> roundPoints, {
    Map<String, PusoyArrangement>? arrangements,
  }) {
    final totals = Map<String, int>.of(state.totalPoints);
    for (final entry in roundPoints.entries) {
      totals[entry.key] = totals[entry.key]! + entry.value;
    }
    return _copy(
      state,
      arrangements: arrangements ?? state.arrangements,
      roundPoints: roundPoints,
      totalPoints: totals,
      status: PusoyRoundStatus.complete,
      matchComplete: state.roundNumber >= config.rounds,
    );
  }

  void _transferNaturalPoints(
    Map<String, int> scores,
    String winner,
    String loser,
    int points,
  ) {
    scores[winner] = scores[winner]! + points;
    scores[loser] = scores[loser]! - points;
  }

  int _compareNatural(
    PusoyNaturalValue a,
    List<Card> aCards,
    PusoyNaturalValue b,
    List<Card> bCards,
  ) {
    final points = a.points.compareTo(b.points);
    if (points != 0) return points;
    final aSuit = aCards.map((card) => card.suit.tiebreakOrder).reduce(max);
    final bSuit = bCards.map((card) => card.suit.tiebreakOrder).reduce(max);
    return aSuit.compareTo(bSuit);
  }

  bool _usesExactlyCards(PusoyArrangement arrangement, List<Card> hand) {
    final rows = [
      ...arrangement.back,
      ...arrangement.middle,
      ...arrangement.front
    ];
    if (arrangement.back.length != 5 ||
        arrangement.middle.length != 5 ||
        arrangement.front.length != 3 ||
        rows.length != 13) {
      return false;
    }
    final rowIndexes = rows.map((card) => card.index).toList()..sort();
    final handIndexes = hand.map((card) => card.index).toList()..sort();
    for (var i = 1; i < rowIndexes.length; i++) {
      if (rowIndexes[i] == rowIndexes[i - 1]) return false;
    }
    for (var i = 0; i < handIndexes.length; i++) {
      if (rowIndexes[i] != handIndexes[i]) return false;
    }
    return true;
  }

  PusoyMatchState _copy(
    PusoyMatchState state, {
    Map<String, PusoyArrangement>? arrangements,
    Map<String, int>? totalPoints,
    Map<String, int>? roundPoints,
    PusoyRoundStatus? status,
    bool? matchComplete,
  }) =>
      PusoyMatchState(
        playerIds: state.playerIds,
        hands: state.hands,
        arrangements: Map.unmodifiable(arrangements ?? state.arrangements),
        naturals: state.naturals,
        totalPoints: Map.unmodifiable(totalPoints ?? state.totalPoints),
        roundPoints: Map.unmodifiable(roundPoints ?? state.roundPoints),
        selectedSeat: state.selectedSeat,
        roundNumber: state.roundNumber,
        status: status ?? state.status,
        matchComplete: matchComplete ?? state.matchComplete,
        config: state.config,
      );
}
