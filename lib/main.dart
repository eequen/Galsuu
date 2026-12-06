import 'package:flutter/material.dart';

void main() => runApp(const GalsuuApp());

/// Root widget. Placeholder until the real table UI lands in Milestone 5.
class GalsuuApp extends StatelessWidget {
  const GalsuuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Galsuu',
      home: Scaffold(
        appBar: AppBar(title: const Text('Galsuu')),
        body: const Center(child: Text('Card tables coming soon')),
      ),
    );
  }
}
