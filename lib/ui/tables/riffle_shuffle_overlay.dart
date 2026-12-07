import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../card_face.dart';
import '../table_theme.dart';

class RiffleShuffleOverlay extends StatefulWidget {
  const RiffleShuffleOverlay({
    super.key,
    required this.onDeal,
    required this.onComplete,
    this.duration = const Duration(milliseconds: 1700),
  });

  final VoidCallback onDeal;
  final VoidCallback onComplete;
  final Duration duration;

  @override
  State<RiffleShuffleOverlay> createState() => _RiffleShuffleOverlayState();
}

class _RiffleShuffleOverlayState extends State<RiffleShuffleOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _dealt = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addListener(_checkDealCue)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onComplete();
      })
      ..forward();
  }

  void _checkDealCue() {
    if (_dealt || _controller.value < 0.72) return;
    _dealt = true;
    widget.onDeal();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned.fill(
    key: const ValueKey('riffle-shuffle-overlay'),
    child: ColoredBox(
      color: TableTheme.feltDark.withValues(alpha: 0.88),
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => _buildCards(_controller.value),
          ),
          Positioned(
            bottom: 38,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => Text(
                _controller.value < 0.72 ? 'SHUFFLING DECK' : 'DEALING CARDS',
                key: const ValueKey('shuffle-phase-label'),
                style: TableTheme.label.copyWith(
                  color: TableTheme.turnGold,
                  fontSize: 13,
                  letterSpacing: 2,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildCards(double progress) => SizedBox(
    width: 280,
    height: 210,
    child: Stack(
      alignment: Alignment.center,
      children: [
        for (var index = 0; index < 8; index++) _buildCard(index, progress),
      ],
    ),
  );

  Widget _buildCard(int index, double progress) {
    final side = index.isEven ? -1.0 : 1.0;
    double x;
    double y;
    double angle;
    double opacity = 1;

    if (progress < 0.18) {
      final split = Curves.easeOut.transform(progress / 0.18);
      x = side * (18 + split * 24);
      y = (index % 4) * 1.4;
      angle = side * (0.03 + split * 0.07);
    } else if (progress < 0.53) {
      final interleave = Curves.easeInOut.transform((progress - 0.18) / 0.35);
      x = side * (42 * (1 - interleave) + 3);
      y = (index % 2 == 0 ? -1 : 1) * interleave * 5 + (index ~/ 2) * 0.7;
      angle = side * (0.1 * (1 - interleave));
    } else if (progress < 0.72) {
      final bridge = Curves.easeInOut.transform((progress - 0.53) / 0.19);
      x = side * 3 * (1 - bridge);
      y = -math.sin(bridge * math.pi) * 12 + (index ~/ 2) * 0.8;
      angle = side * 0.04 * (1 - bridge);
    } else {
      final deal = Curves.easeOut.transform((progress - 0.72) / 0.28);
      final seat = index % 3;
      final targetX = switch (seat) {
        0 => -82.0,
        1 => 0.0,
        _ => 82.0,
      };
      final targetY = seat == 1 ? 48.0 : -38.0;
      x = targetX * deal;
      y = targetY * deal;
      angle = side * deal * 0.16;
      opacity = 1 - deal;
    }

    return Positioned(
      child: Opacity(
        opacity: opacity,
        child: Transform.translate(
          offset: Offset(x, y),
          child: Transform.rotate(
            angle: angle,
            child: CardBack(key: ValueKey('shuffle-card-$index'), width: 50),
          ),
        ),
      ),
    );
  }
}
