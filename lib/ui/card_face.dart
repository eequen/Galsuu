import 'package:flutter/material.dart' hide Card;
import 'package:galsuu_core/core.dart';

import 'table_theme.dart';

/// A face-up playing card: cream card stock, rank in the corner, big suit.
class CardFace extends StatelessWidget {
  const CardFace({super.key, required this.card, this.width = 52});

  final Card card;
  final double width;

  @override
  Widget build(BuildContext context) {
    final red = card.suit.isRed;
    final ink = red ? TableTheme.red : TableTheme.ink;
    final height = width * 1.4;
    final small = width < 30;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: TableTheme.cardCream,
        borderRadius: BorderRadius.circular(width * 0.12),
        border: Border.all(color: TableTheme.ink, width: 1),
        boxShadow: const [
          BoxShadow(color: Color(0x66000000), offset: Offset(1, 2)),
        ],
      ),
      padding: EdgeInsets.all(width * 0.08),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  card.rank.symbol,
                  style: TextStyle(
                    color: ink,
                    fontSize: small ? width * 0.22 : width * 0.3,
                    fontWeight: FontWeight.bold,
                    height: 1,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 1),
              Flexible(
                child: Text(
                  card.suit.symbol,
                  style: TextStyle(color: ink, fontSize: small ? width * 0.2 : width * 0.26, height: 1),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: Text(
                card.suit.symbol,
                style: TextStyle(color: ink, fontSize: small ? width * 0.4 : width * 0.52),
              ),
            ),
          ),
        ],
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
        color: TableTheme.chip,
        borderRadius: BorderRadius.circular(width * 0.12),
        border: Border.all(color: TableTheme.ink, width: 1),
        boxShadow: const [
          BoxShadow(color: Color(0x66000000), offset: Offset(1, 2)),
        ],
      ),
      padding: EdgeInsets.all(width * 0.1),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: TableTheme.chipInk, width: 1.5),
          borderRadius: BorderRadius.circular(width * 0.08),
        ),
        child: Center(
          child: Text(
            'G',
            style: TextStyle(
              color: TableTheme.chipInk,
              fontSize: width * 0.4,
              fontWeight: FontWeight.bold,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      ),
    );
  }
}
