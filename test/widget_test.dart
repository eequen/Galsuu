import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cardgame/main.dart';

void main() {
  testWidgets('home screen offers both variants and a play button',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GalsuuApp());

    expect(find.text('GALSUU'), findsOneWidget);
    expect(find.text('5 Cards'), findsOneWidget);
    expect(find.text('3 Cards'), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
  });

  testWidgets('play opens a table with pot, seats, and the human turn',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GalsuuApp());

    // Select 3 Cards variant (fewer cards = less overflow risk in test)
    await tester.tap(find.text('3 Cards'));
    await tester.pump();

    await tester.tap(find.text('PLAY'));
    await tester.pumpAndSettle();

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
  });
}
