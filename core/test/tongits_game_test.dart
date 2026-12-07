import 'package:test/test.dart';

import 'package:galsuu_core/cards.dart';
import 'package:galsuu_core/games.dart';

void main() {
  TongitsGame game({int? seed = 7}) => TongitsGame(
        playerIds: const ['a', 'b', 'c'],
        config: const TongitsConfig(ante: 2),
        seed: seed,
      );

  test('deals the dealer 13 cards and requires the opening discard', () {
    final state = game().newGame();
    expect(state.hands['a'], hasLength(13));
    expect(state.hands['b'], hasLength(12));
    expect(state.stock, hasLength(15));
    expect(state.actorId, 'a');
    expect(state.phase, TongitsTurnPhase.initialDiscard);
    expect(game().legalActions(state), isNotEmpty);
  });

  test('discard, draw, and discard move turns while preserving cards', () {
    final engine = game();
    var state = engine.newGame();
    state = engine.apply(
      state,
      TongitsDiscard(state.hands['a']!.first),
    );
    expect(state.actorId, 'b');
    expect(state.phase, TongitsTurnPhase.draw);
    state = engine.apply(state, const TongitsDrawStock());
    expect(state.hands['b'], hasLength(13));
    expect(state.phase, TongitsTurnPhase.meld);
    state = engine.apply(
      state,
      TongitsDiscard(state.hands['b']!.first),
    );
    expect(state.actorId, 'c');
    expect(state.stock, hasLength(14));
    expect(state.discardPile, hasLength(2));
  });

  test('illegal discard pickup is rejected unless it forms a meld', () {
    final engine = game();
    final initial = engine.newGame();
    final afterOpeningDiscard = engine.apply(
      initial,
      TongitsDiscard(initial.hands['a']!.first),
    );
    expect(
      () => engine.apply(afterOpeningDiscard, const TongitsTakeDiscardMeld([])),
      throwsArgumentError,
    );
  });

  test('draw challenge resolves on deadwood and pays zero-sum points', () {
    final engine = game(seed: 9);
    final handA = [
      const Card(Suit.diamonds, Rank.ace),
      const Card(Suit.hearts, Rank.ace),
      const Card(Suit.spades, Rank.ace),
    ];
    final handB = [
      const Card(Suit.clubs, Rank.two),
      const Card(Suit.diamonds, Rank.five),
      const Card(Suit.hearts, Rank.seven),
    ];
    final handC = [
      const Card(Suit.spades, Rank.king),
      const Card(Suit.clubs, Rank.queen),
      const Card(Suit.diamonds, Rank.jack),
    ];
    final state = TongitsGameState(
      playerIds: const ['a', 'b', 'c'],
      hands: {
        'a': handA,
        'b': handB,
        'c': handC,
      },
      stock: const [],
      discardPile: const [],
      melds: [
        TongitsMeld(
          ownerId: 'a',
          cards: const [
            Card(Suit.diamonds, Rank.four),
            Card(Suit.hearts, Rank.four),
            Card(Suit.spades, Rank.four),
          ],
        ),
      ],
      playersWithMeld: const {'a'},
      dealerIndex: 0,
      actorId: 'a',
      phase: TongitsTurnPhase.draw,
      drawCaller: null,
      drawResponders: const [],
      challengers: const [],
      result: null,
      config: const TongitsConfig(ante: 2),
    );
    var next = engine.apply(state, const TongitsCallDraw());
    next = engine.apply(next, const TongitsDrawResponse(challenge: true));
    next = engine.apply(next, const TongitsDrawResponse(challenge: false));
    expect(next.isComplete, isTrue);
    expect(next.result!.winnerId, 'a');
    expect(next.result!.pointChanges.values.fold<int>(0, (a, b) => a + b), 0);
  });
}
