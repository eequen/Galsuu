import 'package:test/test.dart';

import 'package:galsuu_core/cards.dart';
import 'package:galsuu_core/games.dart';

void main() {
  PusoyMatchEngine engine({int? seed = 41}) => PusoyMatchEngine(
        playerIds: const ['a', 'b', 'c', 'd'],
        config: const PusoyMatchConfig(rounds: 12, ante: 2),
        seed: seed,
      );

  PusoyArrangement arrangement(List<Card> hand) => PusoyArrangement(
        back: hand.sublist(0, 5),
        middle: hand.sublist(5, 10),
        front: hand.sublist(10, 13),
      );

  PusoyMatchState completeRound(
    PusoyMatchEngine game,
    PusoyMatchState state,
  ) {
    for (final player in state.playerIds) {
      if (state.roundComplete) break;
      state = game.submitArrangement(
        state,
        player,
        arrangement(state.hands[player]!),
      );
    }
    return state;
  }

  test('deals one unique 13-card hand to each of four seats', () {
    final state = engine().newMatch(selectedSeat: 2);
    expect(state.hands.values, everyElement(hasLength(13)));
    expect(state.hands.values.expand((cards) => cards).toSet(), hasLength(52));
    expect(state.bankerIndex, 2);
  });

  test('accepts arrangements only when all 13 dealt cards are used once', () {
    final game = engine();
    final state = game.newMatch(selectedSeat: 0);
    if (state.roundComplete) return;
    final hand = state.hands['a']!;
    final invalid = PusoyArrangement(
      back: [...hand.sublist(0, 4), hand[5]],
      middle: hand.sublist(5, 10),
      front: hand.sublist(10, 13),
    );
    expect(
      () => game.submitArrangement(state, 'a', invalid),
      throwsArgumentError,
    );
  });

  test('four submitted arrangements settle a zero-sum round', () {
    final game = engine();
    final start = game.newMatch(selectedSeat: 1);
    final state = completeRound(game, start);
    expect(state.roundComplete, isTrue);
    expect(
      state.roundPoints.values.fold<int>(0, (a, b) => a + b),
      0,
    );
  });

  test('banker rotates and the match ends after the configured rounds', () {
    final game = engine();
    var state = game.newMatch(selectedSeat: 3);
    for (var round = 1; round <= 12; round++) {
      if (!state.roundComplete) state = completeRound(game, state);
      expect(state.bankerIndex, (3 + round - 1) % 4);
      if (round < 12) state = game.nextRound(state);
    }
    expect(state.matchComplete, isTrue);
    expect(state.roundNumber, 12);
  });
}
