import 'package:flutter/material.dart' hide Action, Card;
import 'package:flutter/services.dart';
import 'package:galsuu_core/core.dart';

import '../game/game_controller.dart';
import 'card_face.dart';
import 'table_theme.dart';

/// The playable table: felt in the middle, seats around, actions at the
/// bottom. Pure Flutter widgets (real card images arrive with Milestone 5).
class TableScreen extends StatelessWidget {
  const TableScreen({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final state = controller.state;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              '${state.variant} · Round ${state.roundNumber}'
              '${controller.gameOver ? ' · Game over' : ''}',
            ),
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(child: _FeltArea(controller: controller)),
                if (controller.humanTurn) _TurnTimerBar(controller: controller),
                _HumanRail(controller: controller),
                _ActionBar(controller: controller),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Felt: opponents, pot, result banner, action ticker.
class _FeltArea extends StatelessWidget {
  const _FeltArea({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final actors = state.roundOrder.isNotEmpty
        ? state.roundOrder
        : state.seatOrder;
    final opponents = [
      for (final seat in state.seatOrder)
        if (seat != GameController.humanId) seat,
    ];
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: TableTheme.felt,
        border: Border.symmetric(
          horizontal: BorderSide(color: TableTheme.wood, width: 6),
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final seat in opponents)
                  _SeatPanel(
                    controller: controller,
                    seatId: seat,
                    isActor: state.actorId == seat,
                    revealed: controller.revealedSeats.contains(seat),
                    index: actors.indexOf(seat),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _PotDisplay(controller: controller),
            const SizedBox(height: 8),
            _StatusBanner(controller: controller),
            const SizedBox(height: 8),
            _ActionTicker(controller: controller),
          ],
        ),
      ),
    );
  }
}

class _PotDisplay extends StatelessWidget {
  const _PotDisplay({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      decoration: BoxDecoration(
        color: TableTheme.feltDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: TableTheme.turnGold, width: 2),
      ),
      child: Column(
        children: [
          const Text(
            'POT',
            style: TextStyle(
              color: TableTheme.chipInk,
              fontSize: 12,
              letterSpacing: 3,
            ),
          ),
          Text(
            '${state.pot}',
            style: const TextStyle(
              color: TableTheme.turnGold,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatefulWidget {
  const _StatusBanner({required this.controller});

  final GameController controller;

  @override
  State<_StatusBanner> createState() => _StatusBannerState();
}

class _StatusBannerState extends State<_StatusBanner>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state;
    final String text;
    final Color color;
    final bool isBotTurn =
        widget.controller.started &&
        widget.controller.state.bettingOpen &&
        widget.controller.state.actorId != null &&
        widget.controller.state.actorId != GameController.humanId &&
        !widget.controller.humanTurn;

    if (widget.controller.gameOver) {
      final holders = [
        for (final e in state.stacks.entries)
          if (e.value > 0) '${e.key} (${e.value})',
      ];
      text = holders.isEmpty
          ? 'Game over — nobody holds money'
          : 'Game over — ${holders.join(' and ')} hold the table';
      color = TableTheme.turnGold;
    } else if (widget.controller.roundOver) {
      final r = widget.controller.roundResult!;
      if (r.winner == null) {
        text = 'No winner — pot ${r.potLeft} carries over';
        color = TableTheme.chipInk;
      } else if (r.wholePot) {
        text = '${r.winner} takes the whole pot (${r.received}) — nobody bet';
        color = TableTheme.turnGold;
      } else {
        text = '${r.winner} wins ${r.received} · pot left ${r.potLeft}';
        color = TableTheme.turnGold;
      }
    } else if (widget.controller.humanTurn) {
      text = 'Your turn';
      color = TableTheme.turnGold;
    } else {
      text = '${state.actorId} is thinking…';
      color = TableTheme.chipInk;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: TableTheme.feltDark,
        borderRadius: BorderRadius.circular(8),
      ),
      child: AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return Opacity(
            opacity: isBotTurn ? _pulseAnimation.value : 1.0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isBotTurn) ...[
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: color, fontSize: 15),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ActionTicker extends StatelessWidget {
  const _ActionTicker({required this.controller});

  final GameController controller;

  String _describe(String playerId, Action action) {
    if (action is FoldAction) return '$playerId folded';
    if (action is BetAction) return '$playerId bet ${action.amount}';
    return '$playerId: $action';
  }

  @override
  Widget build(BuildContext context) {
    final recent = controller.recentActions();
    if (recent.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0x66000000),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          for (final entry in recent)
            Text(
              _describe(entry.playerId, entry.action),
              style: const TextStyle(
                color: TableTheme.chipInk,
                fontSize: 12,
                height: 1.5,
              ),
            ),
        ],
      ),
    );
  }
}

/// One opponent (or the human, via [_HumanRail]) panel.
class _SeatPanel extends StatelessWidget {
  const _SeatPanel({
    required this.controller,
    required this.seatId,
    required this.isActor,
    required this.revealed,
    required this.index,
  });

  final GameController controller;
  final String seatId;
  final bool isActor;
  final bool revealed;
  final int index; // position in acting order; -1 when not seated this round

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final bet = state.bets[seatId] ?? 0;
    final folded = state.folded.contains(seatId);
    final satOut = state.satOut.contains(seatId);
    final allIn = state.allIn.contains(seatId);
    final winner = !state.bettingOpen && state.lastWinner == seatId;
    final cards = state.hands[seatId] ?? const <Card>[];
    final isHuman = seatId == GameController.humanId;

    final badges = <String>[
      if (satOut) 'sat out',
      if (folded) 'folded',
      if (allIn) 'all-in',
      if (winner) 'winner',
      if (bet > 0 && !folded && !satOut) 'bet $bet',
    ];

    return Container(
      width: 168,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: TableTheme.feltDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActor
              ? TableTheme.turnGold
              : winner
              ? TableTheme.turnGold
              : const Color(0x33FFFFFF),
          width: isActor || winner ? 2.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  seatId,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: TableTheme.chipInk,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              if (index >= 0)
                Text(
                  '#${index + 1}',
                  style: const TextStyle(
                    color: Color(0x99FFFFFF),
                    fontSize: 11,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'stack ${state.stacks[seatId] ?? 0}',
            style: const TextStyle(color: TableTheme.turnGold, fontSize: 13),
          ),
          const SizedBox(height: 6),
          if (cards.isEmpty)
            Text(
              satOut ? '—' : 'waiting…',
              style: const TextStyle(color: Color(0x99FFFFFF), fontSize: 12),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final card in cards)
                    Padding(
                      padding: const EdgeInsets.only(right: 3),
                      child: revealed || isHuman
                          ? CardFace(card: card, width: 30)
                          : const CardBack(width: 30),
                    ),
                ],
              ),
            ),
          if (badges.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 4,
              runSpacing: 2,
              children: [
                for (final b in badges)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: b == 'winner' || b == 'all-in'
                          ? TableTheme.turnGold
                          : const Color(0x66FFFFFF),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      b,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: b == 'winner' || b == 'all-in'
                            ? TableTheme.ink
                            : TableTheme.chipInk,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Bottom wood rail: the human's cards, hand rank, and stack.
class _HumanRail extends StatelessWidget {
  const _HumanRail({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final cards = state.hands[GameController.humanId] ?? const <Card>[];
    final handName = controller.handRankName(GameController.humanId);
    final revealed = controller.revealedSeats.contains(GameController.humanId);
    final folded = state.folded.contains(GameController.humanId);
    final satOut = state.satOut.contains(GameController.humanId);
    final bet = state.bets[GameController.humanId] ?? 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: TableTheme.woodLight,
        border: Border(top: BorderSide(color: TableTheme.wood, width: 4)),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'you · stack ${state.stacks[GameController.humanId] ?? 0}'
                '${bet > 0 && !folded ? ' · bet $bet' : ''}',
                style: const TextStyle(
                  color: TableTheme.chipInk,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              if (handName != null && cards.isNotEmpty)
                Text(
                  folded
                      ? 'folded · ${_pretty(handName)}'
                      : 'hand: ${_pretty(handName)}',
                  style: const TextStyle(
                    color: TableTheme.turnGold,
                    fontSize: 12,
                  ),
                )
              else if (satOut)
                const Text(
                  'sat out this round',
                  style: TextStyle(color: TableTheme.chipInk, fontSize: 12),
                ),
            ],
          ),
          const Spacer(),
          if (cards.isNotEmpty)
            Row(
              children: [
                for (final card in cards)
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: (folded && !revealed)
                        ? const CardBack(width: 40)
                        : CardFace(card: card, width: 40),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  static String _pretty(String rankName) {
    if (rankName.isEmpty) return rankName;
    return rankName[0].toUpperCase() + rankName.substring(1);
  }
}

/// Fold / bet controls, deal button, or game-over exit.
class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.gameOver) {
      return const _GameOverBar();
    }
    if (controller.roundOver) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: FilledButton(
          onPressed: () {
            HapticFeedback.lightImpact();
            controller.nextRound();
          },
          style: FilledButton.styleFrom(
            backgroundColor: TableTheme.felt,
            minimumSize: const Size.fromHeight(52),
            textStyle: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          child: const Text('DEAL NEXT ROUND'),
        ),
      );
    }
    if (controller.humanTurn) {
      return _BetBar(controller: controller);
    }
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: Text(
          'waiting for the table…',
          style: const TextStyle(color: Color(0x99FFFFFF)),
        ),
      ),
    );
  }
}

/// Turn timer countdown overlay for human's turn.
class _TurnTimerBar extends StatelessWidget {
  const _TurnTimerBar({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final remaining = controller.turnTimeRemaining;
    if (remaining == null) return const SizedBox.shrink();

    final seconds = (remaining / 1000).ceil();
    final isCritical = remaining <= 5000;
    final color = isCritical ? TableTheme.chip : TableTheme.turnGold;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 6),
      color: TableTheme.woodDark,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.timer, color: color, size: 20),
          const SizedBox(width: 8),
          Text(
            '$seconds s',
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (isCritical) ...[
            const SizedBox(width: 8),
            const Icon(
              Icons.warning_amber_rounded,
              color: TableTheme.chip,
              size: 20,
            ),
          ],
        ],
      ),
    );
  }
}

/// Percentage wheel presets for bet UI (percent of pot).
/// 5%, 10%, 20%, 33%, 50%, 75%, 100% (all-in).
const _percentagePresets = [5, 10, 20, 33, 50, 75, 100];

class _BetBar extends StatefulWidget {
  const _BetBar({required this.controller});

  final GameController controller;

  @override
  State<_BetBar> createState() => _BetBarState();
}

class _BetBarState extends State<_BetBar> {
  int? _selectedPercent;
  int? _manualAmount;

  List<int> get _legalBetAmounts => [
    for (final a in widget.controller.legalActions)
      if (a is BetAction) a.amount,
  ];

  int get _minBet => _legalBetAmounts.isEmpty ? 0 : _legalBetAmounts.first;
  int get _maxBet => _legalBetAmounts.isEmpty ? 0 : _legalBetAmounts.last;
  int get _pot => widget.controller.state.pot;
  bool get _canBet => _legalBetAmounts.isNotEmpty;

  /// Snap a raw amount to the nearest legal multiple of ante within [minBet, maxBet].
  int _snapToLegal(int amount) {
    if (_legalBetAmounts.isEmpty) return _minBet;
    if (amount <= _minBet) return _minBet;
    if (amount >= _maxBet) return _maxBet;
    // Find closest legal bet
    int closest = _legalBetAmounts.first;
    int minDiff = (amount - closest).abs();
    for (final legal in _legalBetAmounts) {
      final diff = (amount - legal).abs();
      if (diff < minDiff) {
        minDiff = diff;
        closest = legal;
      }
    }
    return closest;
  }

  /// Compute bet amount from percentage of pot, snapped to legal.
  int _amountFromPercent(int percent) {
    if (_pot <= 0) return _minBet;
    final raw = (_pot * percent / 100).round();
    // Clamp to stack
    final clamped = raw.clamp(_minBet, _maxBet);
    return _snapToLegal(clamped);
  }

  int get _amountNow {
    if (_manualAmount != null) {
      return _snapToLegal(_manualAmount!.clamp(_minBet, _maxBet));
    }
    if (_selectedPercent != null) {
      return _amountFromPercent(_selectedPercent!);
    }
    return _minBet;
  }

  void _selectPercent(int percent) {
    setState(() {
      _selectedPercent = percent;
      _manualAmount = null;
    });
  }

  void _selectAllIn() {
    setState(() {
      _manualAmount = _maxBet; // all-in = max legal bet (pot or stack, whichever is smaller)
      _selectedPercent = null;
    });
  }

  void _bet() {
    final amount = _amountNow;
    if (amount >= _minBet && amount <= _maxBet) {
      if (amount >= _maxBet) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.lightImpact();
      }
      widget.controller.playAction(BetAction(amount));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: const BoxDecoration(
        color: TableTheme.wood,
        border: Border(top: BorderSide(color: TableTheme.woodLight, width: 2)),
      ),
      child: SafeArea(
        top: false,
        child: !_canBet
            ? Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.controller.variant == GameVariant.fiveCards
                          ? 'High card — a bet needs a pair or better'
                          : 'Only fold is legal',
                      style: const TextStyle(
                        color: TableTheme.chipInk,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  FilledButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      widget.controller.playAction(const FoldAction());
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: TableTheme.chip,
                    ),
                    child: const Text('FOLD'),
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Fold + Bet amount display
                  Row(
                    children: [
                      FilledButton(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          widget.controller.playAction(const FoldAction());
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: TableTheme.chip,
                        ),
                        child: const Text('FOLD'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$_amountNow',
                              style: const TextStyle(
                                color: TableTheme.turnGold,
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'bet · min $_minBet · max $_maxBet',
                              style: const TextStyle(
                                color: Color(0x99FFFFFF),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton(
                        onPressed: _bet,
                        style: FilledButton.styleFrom(
                          backgroundColor: TableTheme.felt,
                          minimumSize: const Size(72, 40),
                        ),
                        child: const Text('BET'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Percentage wheel (horizontal ListView)
                  SizedBox(
                    height: 56,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _percentagePresets.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final percent = _percentagePresets[index];
                        final isSelected = _selectedPercent == percent;
                        final amount = _amountFromPercent(percent);
                        final isAllIn = amount >= _maxBet;
                        return GestureDetector(
                          onTap: () => _selectPercent(percent),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? TableTheme.turnGold
                                  : TableTheme.feltDark,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isSelected
                                    ? TableTheme.turnGold
                                    : const Color(0x44FFFFFF),
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 36),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '$percent%',
                                    style: TextStyle(
                                      color: isSelected
                                          ? TableTheme.ink
                                          : TableTheme.chipInk,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '$amount',
                                    style: TextStyle(
                                      color: isSelected
                                          ? TableTheme.ink
                                          : TableTheme.turnGold,
                                      fontSize: 10,
                                    ),
                                  ),
                                  if (isAllIn)
                                    const Text(
                                      'ALL-IN',
                                      style: TextStyle(
                                        color: TableTheme.chip,
                                        fontSize: 8,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  // All-in button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _maxBet > _minBet ? _selectAllIn : null,
                      icon: const Icon(Icons.all_inclusive, size: 18),
                      label: Text(
                        'ALL-IN ($_maxBet)',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: TableTheme.chip,
                        side: const BorderSide(
                          color: TableTheme.chip,
                          width: 2,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _GameOverBar extends StatelessWidget {
  const _GameOverBar();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: FilledButton(
        onPressed: () => Navigator.of(context).pop(),
        style: FilledButton.styleFrom(
          backgroundColor: TableTheme.chip,
          minimumSize: const Size.fromHeight(52),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        child: const Text('BACK TO HOME'),
      ),
    );
  }
}
