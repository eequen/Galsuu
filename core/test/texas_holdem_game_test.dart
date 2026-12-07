import 'package:test/test.dart';

import 'package:galsuu_core/games.dart';

void main() {
  TexasHoldemGame game({
    List<String> players = const ['a', 'b'],
    Map<String, int> stacks = const {'a': 100, 'b': 100},
    int? seed = 12,
  }) =>
      TexasHoldemGame(
        playerIds: players,
        initialStacks: stacks,
        config: const TexasHoldemConfig(smallBlind: 5, bigBlind: 10),
        seed: seed,
      );

  test('heads-up posts blinds and dealer acts first pre-flop', () {
    final state = game().newHand();
    expect(state.playerIds[state.dealerIndex], 'a');
    expect(state.playerIds[state.smallBlindIndex], 'a');
    expect(state.playerIds[state.bigBlindIndex], 'b');
    expect(state.actorId, 'a');
    expect(state.currentBet, 10);
    expect(state.holeCards.values, everyElement(hasLength(2)));
  });

  test('check/call actions advance streets and settle the pot', () {
    final engine = game();
    var state = engine.newHand();
    state = engine.apply(state, const TexasHoldemCall());
    state = engine.apply(state, const TexasHoldemCheck());
    expect(state.street, TexasHoldemStreet.flop);
    expect(state.communityCards, hasLength(3));

    while (!state.isComplete) {
      final actions = engine.legalActions(state);
      state = engine.apply(
        state,
        actions.any((action) => action is TexasHoldemCheck)
            ? const TexasHoldemCheck()
            : const TexasHoldemCall(),
      );
    }

    expect(state.communityCards, hasLength(5));
    expect(state.payouts.values.fold<int>(0, (a, b) => a + b), 20);
    expect(state.stacks.values.fold<int>(0, (a, b) => a + b), 200);
  });

  test('fold awards blinds and contributions to the remaining player', () {
    final engine = game();
    final state = engine.apply(
      engine.newHand(),
      const TexasHoldemFold(),
    );
    expect(state.isComplete, isTrue);
    expect(state.winners, {'b'});
    expect(state.payouts['b'], 15);
    expect(state.pot, 0);
    expect(state.stacks.values.fold<int>(0, (a, b) => a + b), 200);
  });

  test('both players all-in runs out the board automatically', () {
    final engine = game(stacks: const {'a': 5, 'b': 10});
    final state = engine.newHand();
    expect(state.isComplete, isTrue);
    expect(state.communityCards, hasLength(5));
    expect(state.pot, 0);
    expect(state.stacks.values.fold<int>(0, (a, b) => a + b), 15);
  });

  test('side pots exclude folded players from eligibility', () {
    final pots = TexasHoldemGame.sidePots(
      const {'a': 25, 'b': 50, 'c': 100},
      folded: const {'b'},
    );
    expect(pots.map((pot) => pot.amount), [75, 50, 50]);
    expect(pots[0].eligible, {'a', 'c'});
    expect(pots[1].eligible, {'c'});
    expect(pots[2].eligible, {'c'});
  });
}
