import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galsuu_core/core.dart';

import 'package:cardgame/game/game_controller.dart';
import 'package:cardgame/main.dart';
import 'package:cardgame/ui/table_screen.dart';

void main() {
  testWidgets('home screen offers both variants and a play button', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const GalsuuApp());

    expect(find.text('GALSUU'), findsOneWidget);
    expect(find.text('5 Cards'), findsOneWidget);
    expect(find.text('3 Cards'), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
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
    expect(find.text('8'), findsWidgets);
    expect(find.text('Your turn'), findsOneWidget);
    // Human shown in bottom rail as "you"
    expect(find.textContaining('you'), findsOneWidget);
    expect(find.textContaining('bot1'), findsWidgets);
    expect(find.text('FOLD'), findsOneWidget);
    expect(find.text('BET'), findsOneWidget);

    controller.dispose();
  });
}
