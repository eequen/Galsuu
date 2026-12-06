import 'package:test/test.dart';

import 'package:galsuu_core/cards.dart';
import 'package:galsuu_core/games.dart';

void main() {
  Card c(Suit suit, Rank rank) => Card(suit, rank);

  test('meld validation accepts sets and consecutive ace-low runs', () {
    expect(TongitsRules.validSet([
      c(Suit.diamonds, Rank.king),
      c(Suit.hearts, Rank.king),
      c(Suit.spades, Rank.king),
    ]), isTrue);
    expect(TongitsRules.validRun([
      c(Suit.hearts, Rank.ace),
      c(Suit.hearts, Rank.two),
      c(Suit.hearts, Rank.three),
    ]), isTrue);
    expect(TongitsRules.validRun([
      c(Suit.hearts, Rank.king),
      c(Suit.hearts, Rank.ace),
      c(Suit.hearts, Rank.two),
    ]), isFalse);
  });

  test('sapaw accepts an in-suit next rank or matching set rank', () {
    expect(TongitsRules.canSapaw(
      c(Suit.hearts, Rank.five),
      [
        c(Suit.hearts, Rank.two),
        c(Suit.hearts, Rank.three),
        c(Suit.hearts, Rank.four),
      ],
    ), isTrue);
    expect(TongitsRules.canSapaw(
      c(Suit.clubs, Rank.king),
      [
        c(Suit.diamonds, Rank.king),
        c(Suit.hearts, Rank.king),
        c(Suit.spades, Rank.king),
      ],
    ), isTrue);
  });

  test('discard pickup is legal only when it immediately forms a meld', () {
    expect(TongitsRules.canTakeDiscard([
      c(Suit.diamonds, Rank.ace),
      c(Suit.hearts, Rank.ace),
    ], c(Suit.spades, Rank.ace)), isTrue);
    expect(TongitsRules.canTakeDiscard([
      c(Suit.hearts, Rank.two),
      c(Suit.hearts, Rank.three),
    ], c(Suit.hearts, Rank.five)), isFalse);
  });

  test('deadwood count uses face values and ignores no meld cards', () {
    expect(TongitsRules.deadwoodCount([
      c(Suit.spades, Rank.ace),
      c(Suit.diamonds, Rank.ten),
      c(Suit.hearts, Rank.jack),
      c(Suit.clubs, Rank.five),
    ]), 26);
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
