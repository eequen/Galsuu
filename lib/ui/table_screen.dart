import 'package:flutter/material.dart' hide Action, Card;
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

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final String text;
    final Color color;

    if (controller.gameOver) {
      final holders = [
        for (final e in state.stacks.entries)
          if (e.value > 0) '${e.key} (${e.value})',
      ];
      text = holders.isEmpty
          ? 'Game over — nobody holds money'
          : 'Game over — ${holders.join(' and ')} hold the table';
      color = TableTheme.turnGold;
    } else if (controller.roundOver) {
      final r = controller.roundResult!;
      if (r.winner == null) {
        text = 'No winner — pot ${r.potLeft} carries over';
        color = TableTheme.chipInk;
      } else if (r.wholePot) {
        text = '${r.winner} takes the whole pot (${r.received}) — nobody bet';
        color = TableTheme.turnGold;
      } else {
        text =
            '${r.winner} wins ${r.received} · pot left ${r.potLeft}';
        color = TableTheme.turnGold;
      }
    } else if (controller.humanTurn) {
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
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: color, fontSize: 15),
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
    final winner =
        !state.bettingOpen && state.lastWinner == seatId;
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
            style: const TextStyle(
              color: TableTheme.turnGold,
              fontSize: 13,
            ),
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
          onPressed: controller.nextRound,
          style: FilledButton.styleFrom(
            backgroundColor: TableTheme.felt,
            minimumSize: const Size.fromHeight(52),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          child: const Text('DEAL NEXT ROUND'),
        ),
      );
    }
    if (controller.humanTurn) {
      return _BetBar(controller: controller);
    }
    return const Padding(
      padding: EdgeInsets.all(16),
      child: Center(
        child: Text(
          'waiting for the table…',
          style: TextStyle(color: Color(0x99FFFFFF)),
        ),
      ),
    );
  }
}

class _BetBar extends StatefulWidget {
  const _BetBar({required this.controller});

  final GameController controller;

  @override
  State<_BetBar> createState() => _BetBarState();
}

class _BetBarState extends State<_BetBar> {
  int? _amount;

  List<int> get _betAmounts => [
        for (final a in widget.controller.legalActions)
          if (a is BetAction) a.amount,
      ];

  int get _minBet => _betAmounts.isEmpty ? 0 : _betAmounts.first;

  int get _maxBet => _betAmounts.isEmpty ? 0 : _betAmounts.last;

  int get _ante => widget.controller.ante;

  int get _amountNow {
    final a = _amount;
    if (a != null && a >= _minBet && a <= _maxBet && _betAmounts.contains(a)) {
      return a;
    }
    return _minBet;
  }

  void _step(int direction) {
    setState(() {
      final next = (_amountNow + direction * _ante).clamp(_minBet, _maxBet);
      _amount = next;
    });
  }

  void _bet() {
    final amount = _amountNow;
    if (amount >= _minBet && amount <= _maxBet) {
      widget.controller.playAction(BetAction(amount));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bets = _betAmounts;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: const BoxDecoration(
        color: TableTheme.wood,
        border: Border(top: BorderSide(color: TableTheme.woodLight, width: 2)),
      ),
      child: SafeArea(
        top: false,
        child: bets.isEmpty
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
                    onPressed: () =>
                        widget.controller.playAction(const FoldAction()),
                    style: FilledButton.styleFrom(
                      backgroundColor: TableTheme.chip,
                    ),
                    child: const Text('FOLD'),
                  ),
                ],
              )
            : Row(
                children: [
                  FilledButton(
                    onPressed: () =>
                        widget.controller.playAction(const FoldAction()),
                    style: FilledButton.styleFrom(
                      backgroundColor: TableTheme.chip,
                    ),
                    child: const Text('FOLD'),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _amountNow > _minBet ? () => _step(-1) : null,
                    icon: const Icon(Icons.remove_circle_outline),
                    color: TableTheme.chipInk,
                    disabledColor: const Color(0x66FFFFFF),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$_amountNow',
                          style: const TextStyle(
                            color: TableTheme.turnGold,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'bet · max $_maxBet',
                          style: const TextStyle(
                            color: Color(0x99FFFFFF),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _amountNow < _maxBet ? () => _step(1) : null,
                    icon: const Icon(Icons.add_circle_outline),
                    color: TableTheme.chipInk,
                    disabledColor: const Color(0x66FFFFFF),
                  ),
                  FilledButton(
                    onPressed: _bet,
                    style: FilledButton.styleFrom(
                      backgroundColor: TableTheme.felt,
                    ),
                    child: const Text('BET'),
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
