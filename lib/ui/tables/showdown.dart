import 'dart:async';

import 'package:flutter/material.dart';

import '../table_theme.dart';

/// A "bot1 · FLUSH" badge. [highlighted] adds the brass glow used while that
/// hand is being revealed.
class HandLabel extends StatelessWidget {
  const HandLabel({
    super.key,
    required this.seat,
    required this.hand,
    this.highlighted = false,
  });

  final String seat;
  final String hand;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 200),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: highlighted ? TableTheme.brass : TableTheme.ink,
      borderRadius: BorderRadius.circular(99),
      border: Border.all(
        color: highlighted ? TableTheme.brass : TableTheme.feltMuted,
      ),
      boxShadow: highlighted
          ? const [BoxShadow(color: TableTheme.brass, blurRadius: 10)]
          : null,
    ),
    child: Text(
      '${seat.toUpperCase()} · ${hand.toUpperCase()}',
      style: TableTheme.label.copyWith(
        color: highlighted ? TableTheme.ink : TableTheme.cream,
        fontSize: 9,
      ),
    ),
  );
}

/// Reveals hands one at a time. [builder] receives the seats shown so far and
/// the seat currently highlighted, so the caller can flip cards and glow rows.
class ShowdownReveal extends StatefulWidget {
  const ShowdownReveal({
    super.key,
    required this.seats,
    this.step = const Duration(milliseconds: 700),
    required this.builder,
  });

  final List<String> seats;
  final Duration step;
  final Widget Function(Set<String> revealed, String? highlighted) builder;

  @override
  State<ShowdownReveal> createState() => _ShowdownRevealState();
}

class _ShowdownRevealState extends State<ShowdownReveal> {
  final Set<String> _shown = {};
  Timer? _timer;
  String? _highlight;
  List<String> _signature = const [];

  @override
  void initState() {
    super.initState();
    _restart();
  }

  @override
  void didUpdateWidget(ShowdownReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameSeats(oldWidget.seats, widget.seats)) _restart();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  bool _sameSeats(List<String> a, List<String> b) =>
      a.length == b.length &&
      a.asMap().entries.every((e) => e.value == b[e.key]);

  void _restart() {
    _timer?.cancel();
    _shown.clear();
    _highlight = null;
    _signature = List<String>.of(widget.seats);
    if (_signature.isEmpty) {
      setState(() {});
      return;
    }
    _revealNext();
  }

  void _revealNext() {
    if (!mounted || _shown.length >= _signature.length) return;
    final seat = _signature[_shown.length];
    setState(() {
      _shown.add(seat);
      _highlight = seat;
    });
    if (_shown.length < _signature.length) {
      _timer = Timer(widget.step, _revealNext);
    } else {
      // Keep the last hand glowing for one step, then clear it.
      _timer = Timer(widget.step, () {
        if (!mounted) return;
        setState(() => _highlight = null);
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    Set<String>.of(_shown),
    _highlight,
  );
}
