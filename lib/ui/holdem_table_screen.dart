import 'package:flutter/material.dart' hide Card;
import 'package:galsuu_core/core.dart';

import '../game/holdem_controller.dart';
import 'card_face.dart';
import 'galsuu_components.dart';
import 'table_theme.dart';
import 'tables/tables.dart';

class HoldemTableScreen extends StatelessWidget {
  const HoldemTableScreen({
    super.key,
    required this.controller,
    this.walletBalance = 1000,
  });

  final HoldemController controller;
  final int walletBalance;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final state = controller.state;
      final toCall =
          (state.currentBet - (state.streetContributions['you'] ?? 0)).clamp(
            0,
            state.stacks['you'] ?? 0,
          );
      final subtitle = state.isComplete
          ? 'Hand ${state.handNumber} complete · pot settled'
          : 'Blinds ${TableTheme.formatMoney(controller.ante)} / '
                '${TableTheme.formatMoney(controller.ante * 2)} · '
                'pot ${TableTheme.formatMoney(state.pot)} · '
                '${TableTheme.formatMoney(toCall)} to call';
      final phaseIndex = state.isComplete
          ? 4
          : switch (state.street) {
              TexasHoldemStreet.preFlop => 0,
              TexasHoldemStreet.flop => 1,
              TexasHoldemStreet.turn => 2,
              TexasHoldemStreet.river => 3,
              TexasHoldemStreet.showdown => 4,
            };
      final title = switch (state.street) {
        TexasHoldemStreet.preFlop => 'Pre-flop.',
        TexasHoldemStreet.flop => 'Flop.',
        TexasHoldemStreet.turn => 'Turn.',
        TexasHoldemStreet.river => 'River.',
        TexasHoldemStreet.showdown => 'Showdown.',
      };
      return Scaffold(
        backgroundColor: TableTheme.feltDark,
        body: SafeArea(
          child: Column(
            children: [
              GameTableHeader(
                eyebrow: 'HOLD’EM · TABLE 2 · HAND ${state.handNumber}',
                title: title,
                subtitle: subtitle,
                walletBalance: walletBalance,
                onLeave: () => Navigator.of(context).pop(),
              ),
              PhaseTracker(
                steps: const ['Pre', 'Flop', 'Turn', 'River', 'Show'],
                activeIndex: phaseIndex,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: state.isComplete
                    ? WinnerBanner(
                        title: '${state.winners.map((id) => id.toUpperCase()).join(' & ')} WIN',
                        subtitle: 'Hand ${state.handNumber} · '
                            '${TableTheme.formatMoney(state.payouts['you'] ?? 0)} to you',
                      )
                    : TurnBanner(
                        actor: state.actorId ?? 'the table',
                        isYourTurn: state.actorId == 'you',
                        subtitle: '${state.street.name.toUpperCase()} · ${TableTheme.formatMoney(state.pot)} pot',
                      ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _HoldemSeatRing(controller: controller),
                      const SizedBox(height: 16),
                      _HumanCards(controller: controller),
                      if (state.isComplete) ...[
                        const SizedBox(height: 16),
                        _HandResult(controller: controller),
                      ],
                    ],
                  ),
                ),
              ),
              _ActionPanel(controller: controller),
            ],
          ),
        ),
      );
    },
  );
}

/// Seats arranged around the felt; the board sits in the middle.
class _HoldemSeatRing extends StatelessWidget {
  const _HoldemSeatRing({required this.controller});

  final HoldemController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final dealerId = state.playerIds[state.dealerIndex];
    final revealOrder = state.isComplete
        ? [for (final id in state.playerIds) if (!state.folded.contains(id)) id]
        : const <String>[];
    return ShowdownReveal(
      seats: revealOrder,
      step: const Duration(milliseconds: 700),
      builder: (shown, highlighted) {
        final seats = [
          for (final id in state.playerIds)
            SeatInfo(
              id: id,
              name: id == 'you' ? 'You' : id,
              initials: id == 'you' ? 'KT' : null,
              stack: state.stacks[id] ?? 0,
              active: !state.isComplete && state.actorId == id,
              folded: state.folded.contains(id),
              allIn: state.allIn.contains(id),
              dealer: id == dealerId,
              status: state.folded.contains(id)
                  ? 'Fold'
                  : state.allIn.contains(id)
                  ? 'All-in'
                  : id == state.playerIds[state.smallBlindIndex]
                  ? 'SB'
                  : id == state.playerIds[state.bigBlindIndex]
                  ? 'BB'
                  : null,
              highlighted: highlighted == id,
              handLabel: shown.contains(id)
                  ? controller.handFor(id)?.rank.name ?? 'HAND'
                  : null,
              miniHand: _holeCardsFor(
                id,
                state,
                show: shown.contains(id) || id == 'you',
              ),
            ),
        ];
        return SeatRing(
          seats: seats,
          center: _BoardPanel(controller: controller),
          height: 260,
        );
      },
    );
  }

  Widget? _holeCardsFor(
    String id,
    TexasHoldemState state, {
    required bool show,
  }) {
    final cards = state.holeCards[id];
    if (cards == null || cards.isEmpty) return null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final card in cards)
          Padding(
            padding: const EdgeInsets.only(right: 1),
            child: show
                ? CardFace(card: card, width: 18)
                : const CardBack(width: 18),
          ),
      ],
    );
  }
}

class _BoardPanel extends StatelessWidget {
  const _BoardPanel({required this.controller});

  final HoldemController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      decoration: BoxDecoration(
        color: TableTheme.felt,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: TableTheme.turnGold.withValues(alpha: 0.7)),
      ),
      child: Column(
        children: [
          Text(
            '${state.street.name.toUpperCase()} · POT ${TableTheme.formatMoney(state.pot)}',
            style: const TextStyle(
              color: TableTheme.turnGold,
              letterSpacing: 2,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var index = 0; index < 5; index++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: index < state.communityCards.length
                      ? CardFace(card: state.communityCards[index], width: 42)
                      : _BoardSlot(
                          label: switch (index) {
                            < 3 => 'FLOP',
                            3 => 'TURN',
                            _ => 'RIVER',
                          },
                        ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BoardSlot extends StatelessWidget {
  const _BoardSlot({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 42,
    height: 59,
    child: CustomPaint(
      painter: _DashedSlotPainter(),
      child: Center(
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TableTheme.label.copyWith(
            color: TableTheme.feltMuted,
            fontSize: 7,
          ),
        ),
      ),
    ),
  );
}

class _DashedSlotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = TableTheme.feltMuted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6)),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + 4).clamp(0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + 3;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedSlotPainter oldDelegate) => false;
}

class _HumanCards extends StatelessWidget {
  const _HumanCards({required this.controller});

  final HoldemController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final cards = state.holeCards['you'];
    if (cards == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TableTheme.woodDark,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'YOUR HAND',
              style: TextStyle(
                color: TableTheme.chipInk,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
          ),
          for (final card in cards)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: CardFace(card: card, width: 48),
            ),
        ],
      ),
    );
  }
}

class _HandResult extends StatelessWidget {
  const _HandResult({required this.controller});

  final HoldemController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final result = controller.handFor('you');
    final winners = state.winners.toList();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TableTheme.woodDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TableTheme.turnGold),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            winners.contains('you')
                ? 'YOU WIN ${TableTheme.formatMoney(state.payouts['you'] ?? 0)}'
                : 'HAND COMPLETE · ${winners.join(', ')}',
            style: const TextStyle(
              color: TableTheme.turnGold,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          if (result != null)
            Text(
              'Your hand: ${result.rank.name}',
              style: const TextStyle(color: TableTheme.chipInk),
            ),
          for (final id in state.activePlayerIds)
            if (id != 'you')
              Text(
                '$id · ${state.winners.contains(id) ? 'won' : 'lost'} · '
                '${state.folded.contains(id) ? 'folded' : controller.handFor(id)?.rank.name ?? 'unknown'}',
                style: const TextStyle(color: TableTheme.chipInk),
              ),
        ],
      ),
    );
  }
}

class _ActionPanel extends StatefulWidget {
  const _ActionPanel({required this.controller});

  final HoldemController controller;

  @override
  State<_ActionPanel> createState() => _ActionPanelState();
}

class _ActionPanelState extends State<_ActionPanel> {
  int _selectedRaiseIndex = 0;
  bool _allInSelected = false;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final state = controller.state;
    if (state.isComplete) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
        child: Row(
          children: [
            Expanded(
              child: _ActionButton(
                label: 'LEAVE TABLE',
                color: TableTheme.chip,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            if (!controller.gameOver) ...[
              const SizedBox(width: 8),
              Expanded(
                child: _ActionButton(
                  label: 'NEXT HAND',
                  onPressed: controller.nextHand,
                ),
              ),
            ],
          ],
        ),
      );
    }
    if (!controller.humanTurn) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'The table is playing…',
          textAlign: TextAlign.center,
          style: TextStyle(color: TableTheme.chipInk),
        ),
      );
    }

    final legal = controller.legalActions;
    final raises = legal.whereType<TexasHoldemRaise>().toList();
    final allInAvailable = legal.any((action) => action is TexasHoldemAllIn);
    final raiseIndex = raises.isEmpty
        ? 0
        : _selectedRaiseIndex.clamp(0, raises.length - 1).toInt();
    final selectedRaise = raises.isEmpty ? null : raises[raiseIndex];
    final toCall = (state.currentBet - state.streetContributions['you']!).clamp(
      0,
      state.stacks['you']!,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      decoration: const BoxDecoration(
        color: TableTheme.woodDark,
        border: Border(top: BorderSide(color: TableTheme.turnGold, width: 2)),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          if (raises.isNotEmpty || allInAvailable) ...[
            _QuickAction(
              label: 'MIN',
              selected: !_allInSelected && raiseIndex == 0,
              onTap: () => setState(() {
                _allInSelected = false;
                _selectedRaiseIndex = 0;
              }),
            ),
            _QuickAction(
              label: 'MAX',
              selected:
                  !_allInSelected &&
                  raises.isNotEmpty &&
                  raiseIndex == raises.length - 1,
              onTap: () => setState(() {
                _allInSelected = false;
                _selectedRaiseIndex = raises.isEmpty ? 0 : raises.length - 1;
              }),
            ),
            if (allInAvailable)
              _QuickAction(
                label: 'ALL-IN',
                selected: _allInSelected,
                onTap: () => setState(() => _allInSelected = true),
              ),
          ],
          if (legal.any((action) => action is TexasHoldemFold))
            _ActionButton(
              label: 'FOLD',
              color: TableTheme.chip,
              onPressed: () => controller.playAction(const TexasHoldemFold()),
            ),
          if (legal.any((action) => action is TexasHoldemCheck))
            _ActionButton(
              label: 'CHECK',
              onPressed: () => controller.playAction(const TexasHoldemCheck()),
            ),
          if (legal.any((action) => action is TexasHoldemCall))
            _ActionButton(
              label: 'CALL ${TableTheme.formatMoney(toCall)}',
              onPressed: () => controller.playAction(const TexasHoldemCall()),
            ),
          if (selectedRaise != null)
            _ActionButton(
              label: _allInSelected && allInAvailable
                  ? 'ALL-IN'
                  : 'RAISE ${TableTheme.formatMoney(selectedRaise.total)}',
              color: _allInSelected ? TableTheme.chip : null,
              onPressed: () => controller.playAction(
                _allInSelected && allInAvailable
                    ? const TexasHoldemAllIn()
                    : selectedRaise,
              ),
            ),
          if (selectedRaise == null && allInAvailable)
            _ActionButton(
              label: 'ALL-IN',
              color: TableTheme.chip,
              onPressed: () => controller.playAction(const TexasHoldemAllIn()),
            ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? TableTheme.turnGold : TableTheme.feltDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: TableTheme.turnGold),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: selected ? TableTheme.ink : TableTheme.chipInk,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
        ),
      ),
    ),
  );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.onPressed,
    this.color,
  });

  final String label;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(backgroundColor: color ?? TableTheme.felt),
    onPressed: onPressed,
    child: Text(label),
  );
}
