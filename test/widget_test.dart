import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galsuu_core/core.dart';

import 'package:cardgame/game/game_controller.dart';
import 'package:cardgame/game/pusoy_controller.dart';
import 'package:cardgame/game/tongits_controller.dart';
import 'package:cardgame/main.dart';
import 'package:cardgame/ui/card_face.dart';
import 'package:cardgame/ui/pusoy_table_screen.dart';
import 'package:cardgame/ui/table_screen.dart';
import 'package:cardgame/ui/tongits_table_screen.dart';
import 'package:cardgame/ui/tables/tables.dart';

void main() {
  testWidgets('seat ring fits 2 and 17 seats on a phone', (
    WidgetTester tester,
  ) async {
    for (final count in [2, 17]) {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final seats = [
        for (var i = 0; i < count; i++)
          SeatInfo(
            id: i == 0 ? 'you' : 'bot$i',
            name: i == 0 ? 'You' : 'bot$i',
            initials: i == 0 ? 'KT' : null,
            stack: 500,
          ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SeatRing(
              seats: seats,
              center: const Text('POT'),
              height: 250,
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: '$count seats');
      expect(find.text('POT'), findsOneWidget);
      expect(find.byType(SeatAvatar), findsNWidgets(count));
    }
  });

  testWidgets('showdown reveals hands one at a time', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ShowdownReveal(
            seats: const ['bot1', 'bot2'],
            step: const Duration(milliseconds: 100),
            builder: (shown, highlighted) =>
                Text('${shown.length}:$highlighted'),
          ),
        ),
      ),
    );
    expect(find.text('1:bot1'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('2:bot2'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('2:null'), findsOneWidget);
  });

  testWidgets('turn and winner banners name the seat and the result', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              TurnBanner(actor: 'bot1', isYourTurn: false),
              TurnBanner(actor: 'you', isYourTurn: true),
              WinnerBanner(title: 'bot2 wins', subtitle: 'FLUSH'),
            ],
          ),
        ),
      ),
    );
    expect(find.text('bot1’S TURN'), findsOneWidget);
    expect(find.text('YOUR TURN'), findsOneWidget);
    expect(find.text('BOT2 WINS'), findsOneWidget);
    expect(find.text('FLUSH'), findsOneWidget);
  });

  testWidgets('home screen offers all five solo games', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const GalsuuApp());

    expect(find.text('Ready to play?'), findsOneWidget);
    expect(find.text('CHOOSE YOUR GAME'), findsOneWidget);
    expect(find.text('5 Cards'), findsOneWidget);
    expect(find.text('3 Cards'), findsOneWidget);
    expect(find.text('Hold’em'), findsOneWidget);
    expect(find.text('Tongits'), findsOneWidget);
    expect(find.text('Pusoy'), findsOneWidget);
  });

  testWidgets('Pusoy setup fixes four seats and offers seat selection', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const GalsuuApp());
    await tester.ensureVisible(find.text('Pusoy'));
    await tester.tap(find.text('Pusoy'));
    await tester.pumpAndSettle();

    expect(find.text('NUMBER OF PLAYERS'), findsOneWidget);
    expect(find.text('4 · FIXED'), findsOneWidget);
    expect(find.text('YOUR SEAT'), findsOneWidget);
    expect(find.text('SEAT 1'), findsWidgets);
    expect(find.text('Starting stack'), findsNothing);
  });

  testWidgets('Tongits opens a real solo table with the first discard step', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const GalsuuApp(tableAudio: SilentTableAudio()));
    await tester.ensureVisible(find.text('Tongits'));
    await tester.tap(find.text('Tongits'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('START SOLO TABLE'));
    await tester.pumpAndSettle();

    expect(find.text('TONGITS · TABLE 3'), findsOneWidget);
    expect(find.textContaining('YOUR HAND · 13 CARDS'), findsOneWidget);
    expect(find.text('Select card(s) to see valid actions'), findsOneWidget);
  });

  testWidgets('Tongits riffle-shuffles, deals, then enables the table', (
    WidgetTester tester,
  ) async {
    final controller = TongitsController(
      ante: 2,
      seed: 3,
      botDelay: const Duration(days: 1),
    )..start();
    final audio = _RecordingTableAudio();
    await tester.pumpWidget(
      MaterialApp(
        home: TongitsTableScreen(controller: controller, audio: audio),
      ),
    );
    await tester.pump();

    expect(
      find.byKey(const ValueKey('riffle-shuffle-overlay')),
      findsOneWidget,
    );
    expect(find.text('SHUFFLING DECK'), findsOneWidget);
    expect(audio.shuffleCount, 1);
    final initialCard = tester.getRect(
      find.byKey(const ValueKey('shuffle-card-0')),
    );

    await tester.pump(const Duration(milliseconds: 500));
    expect(
      tester.getRect(find.byKey(const ValueKey('shuffle-card-0'))),
      isNot(initialCard),
    );
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    expect(find.text('DEALING CARDS'), findsOneWidget);
    expect(audio.dealCount, 1);

    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('riffle-shuffle-overlay')), findsNothing);
    expect(find.textContaining('YOUR HAND · 13 CARDS'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Tongits arrange sorts and highlights suggested melds', (
    WidgetTester tester,
  ) async {
    for (final size in [const Size(360, 640), const Size(412, 915)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      TongitsController? availableHand;
      for (var seed = 0; seed < 100; seed++) {
        final candidate = TongitsController(
          ante: 2,
          seed: seed,
          botDelay: const Duration(days: 1),
        )..start();
        if (TongitsRules.suggestMelds(candidate.state.hands['you']!)
            .isNotEmpty) {
          availableHand = candidate;
          break;
        }
        candidate.dispose();
      }
      expect(availableHand, isNotNull);
      final controller = availableHand!;
      await tester.pumpWidget(
        MaterialApp(
          home: TongitsTableScreen(
            controller: controller,
            audio: const SilentTableAudio(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 2000));
      await tester.pump();

      expect(tester.takeException(), isNull, reason: 'Dealt hand at $size');
      final handFinder = find.byKey(const ValueKey('tongits-hand'));
      final cardsFinder = find.descendant(
        of: handFinder,
        matching: find.byType(CardFace),
      );
      expect(cardsFinder, findsNWidgets(controller.state.hands['you']!.length));

      final firstCardRect = tester.getRect(cardsFinder.first);
      final secondCardRect = tester.getRect(cardsFinder.at(1));
      expect(firstCardRect.width, 48);
      expect(secondCardRect.left - firstCardRect.left, 26);
      expect(48 - 26, greaterThanOrEqualTo(0.34 * 48 + 4));

      final suggestions = TongitsRules.suggestMelds(
        controller.state.hands['you']!,
      );
      expect(suggestions, isNotEmpty);
      await tester.ensureVisible(find.text('AUTO-MELD'));
      await tester.tap(find.text('AUTO-MELD'));
      await tester.pump();
      final winningCards = tester
          .widgetList<CardFace>(cardsFinder)
          .where((card) => card.winning)
          .toList();
      expect(winningCards.length, suggestions.expand((meld) => meld).length);

      await tester.ensureVisible(find.text('ARRANGE'));
      await tester.tap(find.text('ARRANGE'));
      await tester.pump();
      final displayedHand = tester
          .widgetList<CardFace>(cardsFinder)
          .map((card) => card.card)
          .toList();
      expect(
        displayedHand,
        TongitsRules.sortByMeldPotential(controller.state.hands['you']!),
      );
      expect(tester.takeException(), isNull, reason: 'Arranged hand at $size');
      await tester.pumpWidget(const SizedBox.shrink());
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('Tongits challenge sheet fits common phone sizes', (
    tester,
  ) async {
    for (final size in [const Size(360, 640), const Size(412, 915)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      final controller = await _findHumanTongitsChallenge(tester);

      await tester.pumpWidget(
        MaterialApp(home: TongitsTableScreen(controller: controller)),
      );
      await tester.pump();

      expect(find.text('DRAW CALLED'), findsOneWidget);
      expect(find.text('CHALLENGE'), findsOneWidget);
      expect(find.text('CALLER · ?? PTS'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('Texas Hold’em opens a table with private and community cards', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const GalsuuApp());
    await tester.ensureVisible(find.text('Hold’em'));
    await tester.tap(find.text('Hold’em'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('START SOLO TABLE'));
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pumpAndSettle();

    expect(find.textContaining('HOLD’EM · TABLE 2 · HAND'), findsOneWidget);
    expect(find.text('YOUR HAND'), findsOneWidget);
    expect(find.textContaining('POT ₱'), findsWidgets);
  });

  testWidgets('Pusoy opens a table and resolves a dealt natural immediately', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const GalsuuApp());
    await tester.ensureVisible(find.text('Pusoy'));
    await tester.tap(find.text('Pusoy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('START SOLO TABLE'));
    await tester.pumpAndSettle();

    expect(find.textContaining('PUSOY · ROUND 1 / 12'), findsOneWidget);
    final arranging = find.textContaining('YOUR HAND').evaluate().isNotEmpty;
    final natural = find
        .textContaining('POINTS PER OPPONENT')
        .evaluate()
        .isNotEmpty;
    expect(arranging || natural, isTrue);
  });

  testWidgets('Pusoy arrangement fits common phone widths', (tester) async {
    for (final size in [const Size(360, 640), const Size(412, 915)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      final controller = PusoyController(selectedSeat: 0, ante: 2, seed: 1)
        ..start();
      expect(controller.roundOver, isFalse);

      await tester.pumpWidget(
        MaterialApp(home: PusoyTableScreen(controller: controller)),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'Dealt hand at $size');
      expect(find.text('FRONT'), findsOneWidget);
      expect(find.text('MIDDLE'), findsOneWidget);
      expect(find.text('BACK'), findsOneWidget);
      expect(find.byType(CardFace), findsNWidgets(13));

      await tester.tap(find.text('START ARRANGING'));
      await tester.pump();
      expect(
        tester.takeException(),
        isNull,
        reason: 'Started arrange at $size',
      );
      await tester.ensureVisible(find.byType(CardFace).first);
      await tester.pumpAndSettle();
      final firstCard = tester
          .widget<CardFace>(find.byType(CardFace).first)
          .card;
      final lastCard = tester.widget<CardFace>(find.byType(CardFace).last).card;
      await tester.tap(find.byType(CardFace).first);
      await tester.ensureVisible(find.byType(CardFace).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CardFace).last);
      await tester.pump();
      expect(controller.front, contains(lastCard));
      expect(controller.back, contains(firstCard));
      expect(find.byType(CardFace), findsNWidgets(13));
      await tester.tap(find.text('AUTO-ARRANGE'));
      await tester.pump();

      expect(find.text('VALID · BACK ≥ MIDDLE ≥ FRONT'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Auto-arranged at $size');
      await tester.tap(find.text('CONFIRM'));
      await tester.pump();
      expect(find.text('ROUND NET'), findsOneWidget);
      expect(find.byType(CardFace), findsNWidgets(52));
      expect(tester.takeException(), isNull, reason: 'Showdown at $size');
      await tester.pumpWidget(const SizedBox.shrink());
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('play opens a table with pot, seats, and the human turn', (
    WidgetTester tester,
  ) async {
    // Create a controller with very long timeout so timer doesn't fire
    final controller = GameController(
      variant: GameVariant.threeCards,
      playerCount: 4,
      ante: 2,
      initialStack: 500,
      botDelay: Duration.zero,
      turnTimeout: Duration(days: 1), // Very long so it doesn't fire in test
    );
    controller.start();

    await tester.pumpWidget(
      MaterialApp(home: TableScreen(controller: controller)),
    );
    await tester.pump();
    await tester.pump();

    // Round 1 was dealt: pot shows the collected antes (4 players x 2).
    expect(find.text('POT'), findsOneWidget);
    // Pot amount appears somewhere
    expect(find.text('₱8'), findsOneWidget);
    expect(find.text('Your turn'), findsOneWidget);
    expect(find.text('YOUR HAND'), findsOneWidget);
    expect(find.text('B'), findsNWidgets(3));
    expect(find.text('KT'), findsOneWidget);
    expect(find.text('FOLD'), findsOneWidget);
    expect(find.text('BET'), findsOneWidget);

    controller.dispose();
  });
}

Future<TongitsController> _findHumanTongitsChallenge(
  WidgetTester tester,
) async {
  for (var seed = 0; seed < 20; seed++) {
    final controller = TongitsController(
      ante: 2,
      seed: seed,
      botDelay: Duration.zero,
    )..start();
    for (
      var turn = 0;
      turn < 300 && !controller.humanChallenge && !controller.roundOver;
      turn++
    ) {
      if (controller.humanTurn) {
        final legal = controller.legalActions;
        TongitsAction? action;
        switch (controller.state.phase) {
          case TongitsTurnPhase.initialDiscard:
          case TongitsTurnPhase.discard:
            final discards = legal.whereType<TongitsDiscard>();
            if (discards.isNotEmpty) action = discards.first;
          case TongitsTurnPhase.draw:
            final pickup = legal.whereType<TongitsTakeDiscardMeld>();
            final stock = legal.whereType<TongitsDrawStock>();
            if (pickup.isNotEmpty) {
              action = pickup.first;
            } else if (stock.isNotEmpty) {
              action = stock.first;
            }
          case TongitsTurnPhase.meld:
            final melds = legal.whereType<TongitsLayMeld>();
            final sapaw = legal.whereType<TongitsSapaw>();
            final discards = legal.whereType<TongitsDiscard>();
            if (melds.isNotEmpty) {
              action = melds.first;
            } else if (sapaw.isNotEmpty) {
              action = sapaw.first;
            } else if (discards.isNotEmpty) {
              action = discards.first;
            }
          case TongitsTurnPhase.response:
          case TongitsTurnPhase.finished:
            break;
        }
        if (action != null) controller.playAction(action);
      }
      await tester.pump(const Duration(milliseconds: 1));
    }
    if (controller.humanChallenge) return controller;
    controller.dispose();
  }
  throw StateError('No seeded Tongits hand reached a human challenge');
}

class _RecordingTableAudio implements TableAudio {
  int shuffleCount = 0;
  int dealCount = 0;

  @override
  Future<void> preload() async {}

  @override
  Future<void> playShuffle() async {
    shuffleCount++;
  }

  @override
  Future<void> playDeal() async {
    dealCount++;
  }

  @override
  Future<void> dispose() async {}
}
