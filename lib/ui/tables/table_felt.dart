import 'package:flutter/material.dart';

import '../table_theme.dart';

/// A physical-feeling table: textured wood rail, brass rim, tinted felt.
/// The centre is supplied by each game (pot, board, discard pile, ...).
class TableFelt extends StatelessWidget {
  const TableFelt({
    super.key,
    required this.center,
    this.height,
    this.compact = false,
    this.overlayBuilder,
  });

  /// Widget placed in the middle of the felt (pot, community cards, etc.).
  final Widget center;

  /// Seats and other widgets layered over the felt, sized to the felt area.
  final Widget Function(BoxConstraints constraints)? overlayBuilder;

  /// Fixed height; null fills the available space.
  final double? height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final inset = compact ? 10.0 : 14.0;
    final radius = height == null ? 36.0 : height! / 2;
    return Container(
      width: double.infinity,
      height: height,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: TableTheme.wood,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: TableTheme.brass, width: 3),
        image: const DecorationImage(
          image: AssetImage('assets/textures/wood_rail.jpg'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(TableTheme.wood, BlendMode.multiply),
        ),
        boxShadow: const [
          BoxShadow(
            color: TableTheme.cardShadow,
            offset: Offset(0, 4),
            blurRadius: 12,
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(inset),
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            color: TableTheme.felt,
            borderRadius: BorderRadius.circular(
              height == null ? 30.0 : (height! - inset * 2) / 2,
            ),
            border: Border.all(
              color: TableTheme.brass.withValues(alpha: 0.55),
              width: 1.5,
            ),
            image: const DecorationImage(
              image: AssetImage('assets/textures/felt_fabric.jpg'),
              fit: BoxFit.cover,
              colorFilter: ColorFilter.mode(TableTheme.felt, BlendMode.color),
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Center(child: center),
              if (overlayBuilder != null)
                Positioned.fill(
                  child: IgnorePointer(
                    child: LayoutBuilder(
                      builder: (context, constraints) =>
                          overlayBuilder!(constraints),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
