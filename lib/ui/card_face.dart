import 'package:flutter/material.dart' hide Card;
import 'package:galsuu_core/core.dart';


/// A face-up playing card: cream card stock, rank in the corner, big suit.
class CardFace extends StatelessWidget {
  const CardFace({super.key, required this.card, this.width = 52});

  final Card card;
  final double width;
  static String assetPath(Card card) {
    final suit = card.suit.name;
    final rank = card.rank.name;
    return 'assets/cards/$suit-$rank.png';
  }

  @override
  Widget build(BuildContext context) {
    final height = width * 1.4;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: -0.06, end: 0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      builder: (context, rotation, child) =>
          Transform.rotate(angle: rotation, child: child),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(width * 0.12),
          boxShadow: const [
            BoxShadow(color: Color(0x66000000), offset: Offset(1, 2)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(width * 0.12),
          child: Image.asset(assetPath(card), fit: BoxFit.contain),
        ),
      ),
    );
  }
}

/// Card back for hidden opponents' cards: solid clay with a cream frame.
class CardBack extends StatelessWidget {
  const CardBack({super.key, this.width = 52});

  final double width;

  @override
  Widget build(BuildContext context) {
    final height = width * 1.4;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(width * 0.12),
        boxShadow: const [
          BoxShadow(color: Color(0x66000000), offset: Offset(1, 2)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(width * 0.12),
        child: Image.asset(
          'assets/cards/card-back-blue.png',
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
