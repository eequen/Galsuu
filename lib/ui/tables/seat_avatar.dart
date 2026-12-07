import 'package:flutter/material.dart';

import '../galsuu_components.dart';
import '../table_theme.dart';
import 'showdown.dart';

/// One seat at the table: initials avatar, stack, status, chips and dealer
/// button. Used inside [SeatRing] and as a standalone opponent panel.
class SeatAvatar extends StatelessWidget {
  const SeatAvatar({
    super.key,
    required this.name,
    this.stack,
    this.initials,
    this.active = false,
    this.folded = false,
    this.dealer = false,
    this.allIn = false,
    this.status,
    this.actionTag,
    this.handLabel,
    this.highlighted = false,
    this.miniHand,
    this.size = 44,
    this.compact = false,
  });

  final String name;
  final int? stack;
  final String? initials;
  final bool active;
  final bool folded;
  final bool dealer;
  final bool allIn;
  final String? status;
  final String? actionTag;
  final String? handLabel;
  final bool highlighted;
  final Widget? miniHand;
  final double size;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final label = initials ?? _initialsOf(name);
    final ring = active && !folded;
    return Opacity(
      opacity: folded ? 0.42 : 1,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (miniHand != null) ...[miniHand!, const SizedBox(height: 4)],
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: TableTheme.ink,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: ring ? TableTheme.brass : TableTheme.feltMuted,
                    width: ring ? 3 : 1.5,
                  ),
                  boxShadow: ring
                      ? const [
                          BoxShadow(
                            color: TableTheme.brass,
                            blurRadius: 12,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  label,
                  style: TableTheme.label.copyWith(
                    color: ring ? TableTheme.brass : TableTheme.cream,
                    fontSize: compact ? 9 : 13,
                  ),
                ),
              ),
              if (dealer)
                Positioned(
                  left: -6,
                  top: -6,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: TableTheme.cream,
                      shape: BoxShape.circle,
                      border: Border.all(color: TableTheme.ink, width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'D',
                      style: TextStyle(
                        color: TableTheme.ink,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (!compact) ...[
            const SizedBox(height: 4),
            Text(
              name,
              style: TableTheme.label.copyWith(
                color: TableTheme.cream,
                fontSize: 10,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (stack != null)
              Text(
                TableTheme.formatMoney(stack!),
                style: TableTheme.money.copyWith(
                  color: TableTheme.brass,
                  fontSize: 11,
                ),
              ),
            const SizedBox(height: 3),
            _ChipStack(allIn: allIn),
          ],
          if (handLabel != null) ...[
            const SizedBox(height: 4),
            HandLabel(
              seat: name,
              hand: handLabel!,
              highlighted: highlighted,
            ),
          ],
          if (handLabel == null && (status != null || actionTag != null)) ...[
            const SizedBox(height: 4),
            ActionTag(
              label: actionTag ?? status!,
              tone: folded
                  ? GalsuuButtonKind.secondary
                  : allIn
                  ? GalsuuButtonKind.primary
                  : GalsuuButtonKind.danger,
            ),
          ],
        ],
      ),
    );
  }

  static String _initialsOf(String name) {
    if (name == 'you') return 'KT';
    final letters = name.replaceAll(RegExp(r'[^A-Za-z]'), '');
    if (letters.isEmpty) return '?';
    return letters.substring(0, 1).toUpperCase();
  }
}

/// Three stacked chips in front of a seat.
class _ChipStack extends StatelessWidget {
  const _ChipStack({required this.allIn});

  final bool allIn;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < 3; i++)
        Container(
          width: 12,
          height: 4,
          margin: EdgeInsets.only(right: i == 2 ? 0 : 1),
          decoration: BoxDecoration(
            color: i == 1
                ? TableTheme.oxblood
                : allIn
                ? TableTheme.brass
                : TableTheme.cream,
            borderRadius: BorderRadius.circular(2),
            border: Border.all(color: TableTheme.ink, width: 0.5),
          ),
        ),
    ],
  );
}
