import 'package:test/test.dart';

import 'package:galsuu_core/cards.dart';
import 'package:galsuu_core/games.dart';

void main() {
  Card c(Suit suit, Rank rank) => Card(suit, rank);

  test('meld validation accepts sets and consecutive ace-low runs', () {
    expect(
        TongitsRules.validSet([
          c(Suit.diamonds, Rank.king),
          c(Suit.hearts, Rank.king),
          c(Suit.spades, Rank.king),
        ]),
        isTrue);
    expect(
        TongitsRules.validRun([
          c(Suit.hearts, Rank.ace),
          c(Suit.hearts, Rank.two),
          c(Suit.hearts, Rank.three),
        ]),
        isTrue);
    expect(
        TongitsRules.validRun([
          c(Suit.hearts, Rank.king),
          c(Suit.hearts, Rank.ace),
          c(Suit.hearts, Rank.two),
        ]),
        isFalse);
  });

  test('meld suggestions select the most cards without reusing any card', () {
    final hand = [
      c(Suit.hearts, Rank.two),
      c(Suit.hearts, Rank.three),
      c(Suit.hearts, Rank.four),
      c(Suit.diamonds, Rank.king),
      c(Suit.hearts, Rank.king),
      c(Suit.spades, Rank.king),
      c(Suit.clubs, Rank.king),
      c(Suit.diamonds, Rank.nine),
    ];

    final suggestions = TongitsRules.suggestMelds(hand);

    expect(suggestions.map((meld) => meld.length), [3, 4]);
    expect(
      suggestions.every(
        (meld) => TongitsRules.validRun(meld) || TongitsRules.validSet(meld),
      ),
      isTrue,
    );
    expect(suggestions.expand((meld) => meld).toSet(), hasLength(7));
    expect(
      suggestions.expand((meld) => meld).length,
      suggestions.expand((meld) => meld).toSet().length,
    );
  });

  test('hand arrangement groups suggested melds before sorted deadwood', () {
    final hand = [
      c(Suit.diamonds, Rank.nine),
      c(Suit.spades, Rank.king),
      c(Suit.hearts, Rank.three),
      c(Suit.diamonds, Rank.king),
      c(Suit.hearts, Rank.two),
      c(Suit.hearts, Rank.king),
      c(Suit.hearts, Rank.four),
      c(Suit.clubs, Rank.king),
    ];

    final arranged = TongitsRules.sortByMeldPotential(hand);

    expect(arranged, hasLength(hand.length));
    expect(arranged.take(3), [
      c(Suit.hearts, Rank.two),
      c(Suit.hearts, Rank.three),
      c(Suit.hearts, Rank.four),
    ]);
    expect(
      arranged.skip(3).take(4).toSet(),
      {
        c(Suit.diamonds, Rank.king),
        c(Suit.hearts, Rank.king),
        c(Suit.spades, Rank.king),
        c(Suit.clubs, Rank.king),
      },
    );
    expect(arranged.last, c(Suit.diamonds, Rank.nine));
  });

  test('meld suggestions handle ace-low runs and hands with no meld', () {
    expect(
      TongitsRules.suggestMelds([
        c(Suit.hearts, Rank.ace),
        c(Suit.hearts, Rank.two),
        c(Suit.hearts, Rank.three),
      ]),
      [
        [
          c(Suit.hearts, Rank.ace),
          c(Suit.hearts, Rank.two),
          c(Suit.hearts, Rank.three),
        ],
      ],
    );
    expect(
      TongitsRules.suggestMelds([
        c(Suit.hearts, Rank.ace),
        c(Suit.diamonds, Rank.four),
      ]),
      isEmpty,
    );
  });

  test('meld suggestions maximize coverage across overlapping melds', () {
    final hand = [
      c(Suit.hearts, Rank.five),
      c(Suit.hearts, Rank.six),
      c(Suit.hearts, Rank.seven),
      c(Suit.hearts, Rank.eight),
      c(Suit.diamonds, Rank.six),
      c(Suit.spades, Rank.six),
      c(Suit.diamonds, Rank.seven),
      c(Suit.spades, Rank.seven),
    ];

    final suggestions = TongitsRules.suggestMelds(hand);

    expect(suggestions.map((meld) => meld.length), [3, 3]);
    expect(suggestions.expand((meld) => meld).toSet(), hasLength(6));
    expect(
      suggestions.expand((meld) => meld).toSet(),
      containsAll([
        c(Suit.hearts, Rank.six),
        c(Suit.hearts, Rank.seven),
        c(Suit.diamonds, Rank.six),
        c(Suit.spades, Rank.six),
        c(Suit.diamonds, Rank.seven),
        c(Suit.spades, Rank.seven),
      ]),
    );
  });

  test('meld suggestions prefer higher deadwood value when coverage ties', () {
    final hand = [
      c(Suit.hearts, Rank.ace),
      c(Suit.hearts, Rank.two),
      c(Suit.hearts, Rank.three),
      c(Suit.diamonds, Rank.three),
      c(Suit.spades, Rank.three),
    ];

    expect(
      TongitsRules.suggestMelds(hand),
      [
        [
          c(Suit.diamonds, Rank.three),
          c(Suit.hearts, Rank.three),
          c(Suit.spades, Rank.three),
        ],
      ],
    );
  });

  test('sapaw accepts an in-suit next rank or matching set rank', () {
    expect(
        TongitsRules.canSapaw(
          c(Suit.hearts, Rank.five),
          [
            c(Suit.hearts, Rank.two),
            c(Suit.hearts, Rank.three),
            c(Suit.hearts, Rank.four),
          ],
        ),
        isTrue);
    expect(
        TongitsRules.canSapaw(
          c(Suit.clubs, Rank.king),
          [
            c(Suit.diamonds, Rank.king),
            c(Suit.hearts, Rank.king),
            c(Suit.spades, Rank.king),
          ],
        ),
        isTrue);
  });

  test('discard pickup is legal only when it immediately forms a meld', () {
    expect(
        TongitsRules.canTakeDiscard([
          c(Suit.diamonds, Rank.ace),
          c(Suit.hearts, Rank.ace),
        ], c(Suit.spades, Rank.ace)),
        isTrue);
    expect(
        TongitsRules.canTakeDiscard([
          c(Suit.hearts, Rank.two),
          c(Suit.hearts, Rank.three),
        ], c(Suit.hearts, Rank.five)),
        isFalse);
  });

  test('deadwood count uses face values and ignores no meld cards', () {
    expect(
        TongitsRules.deadwoodCount([
          c(Suit.spades, Rank.ace),
          c(Suit.diamonds, Rank.ten),
          c(Suit.hearts, Rank.jack),
          c(Suit.clubs, Rank.five),
        ]),
        26);
  });

  test('draw call resolves folds and challenges', () {
    expect(TongitsRules.resolveDraw(10, 8, challenge: false),
        TongitsDrawResult.callerWins);
    expect(TongitsRules.resolveDraw(10, 8, challenge: true),
        TongitsDrawResult.challengerWins);
    expect(TongitsRules.resolveDraw(8, 8, challenge: true),
        TongitsDrawResult.challengerWins);
  });

  test('new game deals 13 to dealer and 12 to other players', () {
    final engine = TongitsEngine(
      playerIds: const ['d', 'p2', 'p3'],
      seed: 42,
    );
    final state = engine.newGame();
    expect(state.hands['d'], hasLength(13));
    expect(state.hands['p2'], hasLength(12));
    expect(state.hands['p3'], hasLength(12));
    expect(state.stock, hasLength(15));
  });
}
