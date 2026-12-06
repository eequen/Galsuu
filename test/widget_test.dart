import 'package:flutter_test/flutter_test.dart';

import 'package:cardgame/main.dart';

void main() {
  testWidgets('app renders placeholder home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const GalsuuApp());

    expect(find.text('Galsuu'), findsOneWidget);
    expect(find.text('Card tables coming soon'), findsOneWidget);
  });
}
