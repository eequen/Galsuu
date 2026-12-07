import 'package:flutter/material.dart';

import '../table_theme.dart';

/// Loud, readable "whose turn is it" banner shown on every table.
class TurnBanner extends StatelessWidget {
  const TurnBanner({
    super.key,
    required this.actor,
    this.isYourTurn = false,
    this.label,
    this.subtitle,
    this.trailing,
  });

  /// Seat name or a ready-made message such as "Your turn".
  final String actor;
  final bool isYourTurn;
  /// Override the generated uppercase label when a game already has copy.
  final String? label;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final color = isYourTurn ? TableTheme.brass : TableTheme.cream;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: TableTheme.ink,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isYourTurn ? TableTheme.brass : TableTheme.feltMuted,
          width: isYourTurn ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isYourTurn ? Icons.play_arrow_rounded : Icons.hourglass_top_rounded,
            color: color,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label ?? (isYourTurn ? 'YOUR TURN' : '$actor’S TURN'),
                  style: TableTheme.label.copyWith(
                    color: color,
                    fontSize: 13,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TableTheme.secondary.copyWith(fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Full-width result banner naming the winner and what they won with.
class WinnerBanner extends StatelessWidget {
  const WinnerBanner({
    super.key,
    required this.title,
    this.subtitle,
    this.tone = WinnerBannerTone.win,
  });

  final String title;
  final String? subtitle;
  final WinnerBannerTone tone;

  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      WinnerBannerTone.win => TableTheme.brass,
      WinnerBannerTone.info => TableTheme.cream,
      WinnerBannerTone.loss => TableTheme.danger,
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: TableTheme.ink,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        children: [
          Text(
            title.toUpperCase(),
            textAlign: TextAlign.center,
            style: TableTheme.display.copyWith(color: color, fontSize: 20),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: TableTheme.secondary.copyWith(fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

enum WinnerBannerTone { win, info, loss }
