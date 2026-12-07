import 'dart:math';

import 'package:flutter/material.dart';

import 'seat_avatar.dart';
import 'table_felt.dart';

/// Visual state of one seat around the table.
class SeatInfo {
  const SeatInfo({
    required this.id,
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
  });

  final String id;
  final String name;
  final String? initials;
  final int? stack;
  final bool active;
  final bool folded;
  final bool dealer;
  final bool allIn;
  final String? status;
  final String? actionTag;
  final String? handLabel;
  final bool highlighted;
  final Widget? miniHand;
}

/// Places seats evenly around an oval table. The first seat sits at the bottom
/// (the human); the rest fill the ring clockwise. Works from 2 to 17 seats.
class SeatRing extends StatelessWidget {
  const SeatRing({
    super.key,
    required this.seats,
    required this.center,
    this.height,
    this.compact,
  });

  final List<SeatInfo> seats;
  final Widget center;
  final double? height;
  final bool? compact;

  @override
  Widget build(BuildContext context) {
    final compactSeats = compact ?? seats.length > 6;
    final avatarSize = compactSeats ? 28.0 : 42.0;
    return TableFelt(
      height: height,
      compact: compactSeats,
      center: center,
      overlayBuilder: (constraints) {
        final cx = constraints.maxWidth / 2;
        final cy = constraints.maxHeight / 2;
        final rx = max(20.0, constraints.maxWidth * 0.38 - avatarSize / 2);
        final ry = max(20.0, constraints.maxHeight * 0.36 - avatarSize / 2);
        return Stack(
          children: [
            for (var i = 0; i < seats.length; i++)
              _positionedSeat(
                seats[i],
                angle: pi / 2 + 2 * pi * i / seats.length,
                cx: cx,
                cy: cy,
                rx: rx,
                ry: ry,
                size: avatarSize,
                compact: compactSeats,
              ),
          ],
        );
      },
    );
  }

  Widget _positionedSeat(
    SeatInfo seat, {
    required double angle,
    required double cx,
    required double cy,
    required double rx,
    required double ry,
    required double size,
    required bool compact,
  }) {
    final width = compact ? 44.0 : 84.0;
    final left = cx + rx * cos(angle) - width / 2;
    final top = cy + ry * sin(angle) - size / 2;
    return Positioned(
      left: left,
      top: top,
      width: width,
      child: SeatAvatar(
        name: seat.name,
        initials: seat.initials,
        stack: seat.stack,
        active: seat.active,
        folded: seat.folded,
        dealer: seat.dealer,
        allIn: seat.allIn,
        status: seat.status,
        actionTag: seat.actionTag,
        handLabel: seat.handLabel,
        highlighted: seat.highlighted,
        miniHand: seat.miniHand,
        size: size,
        compact: compact,
      ),
    );
  }
}
