import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ui/home_screen.dart';
import 'ui/table_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const GalsuuApp());
}

/// Root widget: card-room theme + home screen (game picker and solo setup).
class GalsuuApp extends StatelessWidget {
  const GalsuuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Galsuu',
      debugShowCheckedModeBanner: false,
      theme: TableTheme.build(),
      home: const HomeScreen(),
    );
  }
}
