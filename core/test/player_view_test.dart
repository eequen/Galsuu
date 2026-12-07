import 'package:test/test.dart';

import 'package:galsuu_core/cards.dart';
import 'package:galsuu_core/players.dart';

void main() {
  group('PlayerView', () {
    final config = GameConfig(ante: 2);

    PlayerView makeView({
      String playerId = 'p1',
      Map<String, int>? currentBets,
      Map<String, bool>? folded,
      int currentTurnIndex = 0,
      int stack = 100,
    }) {
      return PlayerView(
        playerId: playerId,
        holeCards: const [Card(Suit.diamonds, Rank.ace), Card(Suit.hearts, Rank.ace)],
        publicCards: const [],
        pot: 20,
        stack: stack,
        allStacks: const {'p1': 100, 'p2': 80},
        currentBets: currentBets ?? const {'p1': 0, 'p2': 0},
        totalBets: const {'p1': 2, 'p2': 2},
        folded: folded ?? const {'p1': false, 'p2': false},
        currentTurnIndex: currentTurnIndex,
        seatOrder: const ['p1', 'p2'],
        ante: 2,
        actionHistory: const [],
        config: config,
      );
    }

    test('isMyTurn reflects currentTurnIndex and seat order', () {
      expect(makeView(currentTurnIndex: 0).isMyTurn, true);
      expect(makeView(currentTurnIndex: 1).isMyTurn, false);
      expect(makeView(playerId: 'p2', currentTurnIndex: 1).isMyTurn, true);
    });

    test('isFolded reflects folded map', () {
      expect(makeView().isFolded, false);
      expect(makeView(folded: {'p1': true, 'p2': false}).isFolded, true);
    });

    test('isAllIn is true only when stack is zero', () {
      expect(makeView(stack: 0).isAllIn, true);
      expect(makeView(stack: 1).isAllIn, false);
    });

    test('toCall is the difference to the highest bet', () {
      expect(makeView(currentBets: {'p1': 4, 'p2': 0}).toCall, 0);
      expect(makeView(currentBets: {'p1': 4, 'p2': 6}).toCall, 2);
    });

    test('minBet is the ante and maxBet is the stack', () {
      final view = makeView(stack: 50);
      expect(view.minBet, 2);
      expect(view.maxBet, 50);
    });

    test('GameConfig holds tunable values', () {
      expect(config.ante, 2);
      expect(config.anteCollectionMultiplier, 2);
      expect(config.maxPlayers5Cards, 10);
      expect(config.maxPlayers3Cards, 17);
      expect(config.keepOrderOnNoWinner, true);
      expect(config.payoutMultiplier, 1);
    });

    test('PacingConfig defaults are unhurried and tunable', () {
      const pacing = PacingConfig();
      expect(pacing.botDelay, 900);
      expect(pacing.dealDelay, 300);
      expect(pacing.revealDelay, 700);
      expect(pacing.streetDelay, 1000);
      expect(pacing.bot, const Duration(milliseconds: 900));
      expect(const PacingConfig(botDelay: 400), isNot(pacing));
    });

    test('GameConfig equality compares all tunables', () {
      expect(const GameConfig(ante: 2), config);
      expect(const GameConfig(ante: 3), isNot(config));
      expect(
        const GameConfig(ante: 2, keepOrderOnNoWinner: false),
        isNot(config),
      );
      expect(const GameConfig(ante: 2, payoutMultiplier: 2), isNot(config));
    });
  });

  group('BotPlayer', () {
    test('decide returns one of the legal actions', () async {
      final bot = BotPlayer('bot1');
      const actions = [FoldAction(), BetAction(4)];
      final view = PlayerView(
        playerId: 'bot1',
        holeCards: const [],
        publicCards: const [],
        pot: 0,
        stack: 100,
        allStacks: const {},
        currentBets: const {},
        totalBets: const {},
        folded: const {},
        currentTurnIndex: 0,
        seatOrder: const ['bot1'],
        ante: 2,
        actionHistory: const [],
        config: const GameConfig(ante: 2),
      );
      final action = await bot.decide(view, actions);
      expect(actions, contains(action));
    });
  });
}