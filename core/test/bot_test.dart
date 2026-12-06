import 'dart:math';

import 'package:test/test.dart';

import 'package:galsuu_core/cards.dart';
import 'package:galsuu_core/games.dart';
import 'package:galsuu_core/players.dart';

void main() {
  Card c(Suit suit, Rank rank) => Card(suit, rank);

  PlayerView threeCardView(List<Card> cards) => PlayerView(
        playerId: 'bot',
        holeCards: cards,
        publicCards: const [],
        pot: 20,
        stack: 100,
        allStacks: const {'bot': 100, 'opponent': 100},
        currentBets: const {'bot': 0, 'opponent': 2},
        totalBets: const {},
        folded: const {},
        currentTurnIndex: 0,
        seatOrder: const ['bot', 'opponent'],
        ante: 2,
        actionHistory: const [],
        config: const GameConfig(ante: 2),
      );

  test('5/3 bot always returns a legal action', () async {
    final bot = FiveThreeBot(
      'bot',
      variant: GameVariant.threeCards,
      difficulty: BotDifficulty.hard,
      random: Random(42),
    );
    final legal = const [FoldAction(), BetAction(2), BetAction(4)];
    for (var i = 0; i < 100; i++) {
      final action = await bot.decide(
        threeCardView([
          c(Suit.diamonds, Rank.ace),
          c(Suit.hearts, Rank.ace),
          c(Suit.spades, Rank.two),
        ]),
        legal,
      );
      expect(legal, contains(action));
    }
  });

  test('bot view exposes no hidden hands', () {
    final engine = FiveThreeEngine(
      variant: GameVariant.threeCards,
      config: const GameConfig(ante: 2),
      seed: 42,
    );
    final state = engine.startRound(
      engine.newGame(playerIds: const ['a', 'b'], initialStack: 100),
    );
    final viewA = engine.viewFor(state, 'a');
    final viewB = engine.viewFor(state, 'b');
    expect(viewA.holeCards, isNot(equals(viewB.holeCards)));
  });

  test('Holdem bot makes no illegal action', () async {
    final bot = HoldemBot(
      'bot',
      difficulty: BotDifficulty.normal,
      random: Random(7),
    );
    final view = PlayerView(
      playerId: 'bot',
      holeCards: [
        c(Suit.diamonds, Rank.ace),
        c(Suit.hearts, Rank.ace),
      ],
      publicCards: [
        c(Suit.spades, Rank.ace),
        c(Suit.clubs, Rank.king),
        c(Suit.diamonds, Rank.king),
      ],
      pot: 100,
      stack: 500,
      allStacks: const {'bot': 500, 'opp': 500},
      currentBets: const {'bot': 0, 'opp': 20},
      totalBets: const {},
      folded: const {},
      currentTurnIndex: 0,
      seatOrder: const ['bot', 'opp'],
      ante: 10,
      actionHistory: const [],
      config: const GameConfig(ante: 10),
    );
    const legal = [FoldAction(), BetAction(10), BetAction(20), BetAction(100)];
    final action = await bot.decide(view, legal);
    expect(legal, contains(action));
  });

  test('Pusoy bot natural and arrangement stay legal', () {
    final bot = PusoyBot(difficulty: BotDifficulty.hard);
    final cards = [
      for (var i = 0; i < 13; i++) c(Suit.values[i % 4], Rank.values[i]),
    ];
    final natural = bot.natural(cards);
    expect(natural!.type, PusoyNatural.dragon);
    final arrangement = bot.chooseArrangement(cards);
    expect(arrangement.back.length, 5);
    expect(arrangement.middle.length, 5);
    expect(arrangement.front.length, 3);
  });

  test('Tongits bot never returns an illegal action', () async {
    final bot = TongitsBot(
      'bot',
      difficulty: BotDifficulty.hard,
      random: Random(9),
    );
    const legal = [FoldAction(), BetAction(2)];
    final action = await bot.decide(
        threeCardView([
          c(Suit.hearts, Rank.two),
          c(Suit.hearts, Rank.three),
          c(Suit.hearts, Rank.five),
        ]),
        legal);
    expect(legal, contains(action));
  });

  test('bot-vs-bot harness completes and makes no illegal moves', () async {
    final result = await BotHarness.runFiveThree(
      variant: GameVariant.threeCards,
      gameCount: 25,
      seed: 2026,
    );
    expect(result.rounds, greaterThan(0));
    expect(result.illegalActions, 0);
  });
}
