import 'package:flutter/material.dart' hide Card;
import 'package:galsuu_core/core.dart';

import 'table_theme.dart';

/// A face-up playing card: cream card stock, rank in the corner, big suit.
class CardFace extends StatelessWidget {
  const CardFace({
    super.key,
    required this.card,
    this.width = 52,
    this.selected = false,
    this.dimmed = false,
    this.winning = false,
  });

  final Card card;
  final double width;
  final bool selected;
  final bool dimmed;
  final bool winning;

  static String assetPath(Card card) {
    final suit = card.suit.name;
    final rank = card.rank.name;
    return 'assets/cards/$suit-$rank.png';
  }

  @override
  Widget build(BuildContext context) {
    final height = width * 1.4;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      width: width,
      height: height,
      transform: Matrix4.translationValues(0, selected ? -14 : 0, 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(width * 0.07),
        boxShadow: [
          BoxShadow(
            color: TableTheme.ink.withValues(alpha: 0.25),
            offset: const Offset(2, 2),
            blurRadius: 4,
          ),
          if (winning)
            BoxShadow(
              color: TableTheme.cardBrass.withValues(alpha: 0.55),
              blurRadius: 12,
              spreadRadius: 2,
            ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(width * 0.07),
        border: selected
            ? Border.all(color: TableTheme.cardBrass, width: 2)
            : null,
      ),
      child: Opacity(
        opacity: dimmed ? 0.45 : 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(width * 0.07),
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
        borderRadius: BorderRadius.circular(width * 0.07),
        boxShadow: const [
          BoxShadow(
            color: TableTheme.cardShadow,
            offset: Offset(2, 2),
            blurRadius: 4,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(width * 0.07),
        child: Image.asset(
          'assets/cards/card-back-blue.png',
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
