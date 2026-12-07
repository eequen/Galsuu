import 'dart:math' as math;

import 'package:flutter/material.dart' hide Action, Card;
import 'package:flutter/services.dart';
import 'package:galsuu_core/core.dart';

import '../game/game_controller.dart';
import 'card_face.dart';
import 'galsuu_components.dart';
import 'table_theme.dart';
import 'tables/tables.dart';

/// The playable table: felt in the middle, seats around, actions at the bottom.
class TableScreen extends StatefulWidget {
  const TableScreen({
    super.key,
    required this.controller,
    this.walletBalance = 1000,
  });

  final GameController controller;
  final int walletBalance;

  @override
  State<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends State<TableScreen> {
  bool _peeked = false;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      final state = controller.state;
      final gameName = state.variant == GameVariant.fiveCards
          ? '5 CARDS'
          : '3 CARDS';
      final humanBet = state.bets[GameController.humanId] ?? 0;
      final legalBets = controller.legalActions.whereType<BetAction>().toList();
      final subtitle = controller.humanTurn
          ? 'Pot ${TableTheme.formatMoney(state.pot)} · bet up to '
                '${TableTheme.formatMoney(legalBets.isEmpty ? 0 : legalBets.last.amount)}'
          : 'Pot ${TableTheme.formatMoney(state.pot)} · '
                'your stack ${TableTheme.formatMoney(state.stacks[GameController.humanId] ?? 0)}'
                '${humanBet > 0 ? ' · bet ${TableTheme.formatMoney(humanBet)}' : ''}';
      return Scaffold(
        backgroundColor: TableTheme.feltDark,
        body: SafeArea(
          child: Column(
            children: [
              GameTableHeader(
                eyebrow: '$gameName · TABLE 1 · ROUND ${state.roundNumber}',
                title: controller.roundOver
                    ? 'Cards up.'
                    : controller.humanTurn
                    ? 'Your move.'
                    : 'Ante up.',
                subtitle: subtitle,
                walletBalance: widget.walletBalance,
              ),
              PhaseTracker(
                steps: state.variant == GameVariant.fiveCards
                    ? const ['Ante', 'Deal', 'Bet', 'Show', 'Result']
                    : const ['Seat', 'Deal', 'Peek', 'Show', 'Result'],
                activeIndex: controller.roundOver ? 4 : 2,
              ),
              Expanded(child: _FeltArea(controller: controller)),
              if (controller.humanTurn) _TurnTimerBar(controller: controller),
              _HumanRail(
                controller: controller,
                faceDown: state.variant == GameVariant.threeCards && !_peeked,
              ),
              _ActionBar(
                controller: controller,
                showPeek: state.variant == GameVariant.threeCards && !_peeked,
                onPeek: () => setState(() => _peeked = true),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Felt: seat ring, pot, status banner and action ticker.
class _FeltArea extends StatelessWidget {
  const _FeltArea({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final revealedSet = controller.revealedSeats;
    final revealOrder = [
      for (final id in state.seatOrder)
        if (revealedSet.contains(id)) id,
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          ShowdownReveal(
            seats: revealOrder,
            step: const Duration(milliseconds: 700),
            builder: (shown, highlighted) {
              final seats = [
                for (final id in state.seatOrder)
                  SeatInfo(
                    id: id,
                    name: id == GameController.humanId ? 'You' : id,
                    initials: id == GameController.humanId ? 'KT' : null,
                    stack: state.stacks[id] ?? 0,
                    active: state.bettingOpen && state.actorId == id,
                    folded: state.folded.contains(id) ||
                        state.satOut.contains(id),
                    allIn: (state.stacks[id] ?? 0) == 0,
                    status: state.folded.contains(id) ||
                            state.satOut.contains(id)
                        ? 'Fold'
                        : null,
                    highlighted: highlighted == id,
                    handLabel: shown.contains(id)
                        ? controller.handRankName(id)?.toUpperCase() ?? 'HAND'
                        : null,
                    miniHand: shown.contains(id)
                        ? _MiniHand(cards: state.hands[id] ?? const [])
                        : null,
                  ),
              ];
              return SeatRing(
                seats: seats,
                center: _PotDisplay(controller: controller),
                height: 248,
              );
            },
          ),
          const SizedBox(height: 8),
          _StatusBanner(controller: controller),
          const SizedBox(height: 8),
          _ActionTicker(controller: controller),
        ],
      ),
    );
  }
}

/// Tiny face-up hand shown above a revealed seat.
class _MiniHand extends StatelessWidget {
  const _MiniHand({required this.cards});

  final List<Card> cards;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [for (final card in cards) CardFace(card: card, width: 16)],
  );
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
            TableTheme.formatMoney(state.pot),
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
    final bool isBotTurn =
        widget.controller.started &&
        state.bettingOpen &&
        state.actorId != null &&
        state.actorId != GameController.humanId &&
        !widget.controller.humanTurn;

    if (widget.controller.gameOver || widget.controller.roundOver) {
      if (widget.controller.gameOver) {
        final holders = [
          for (final e in state.stacks.entries)
            if (e.value > 0) '${e.key} (${e.value})',
        ];
        return WinnerBanner(
          title: holders.isEmpty
              ? 'Game over'
              : 'Game over · ${holders.first.split(' ').first} holds the table',
          subtitle: 'No more hands to play',
          tone: WinnerBannerTone.info,
        );
      }
      final r = widget.controller.roundResult!;
      if (r.winner == null) {
        return WinnerBanner(
          title: 'No winner',
          subtitle: 'Pot ${TableTheme.formatMoney(r.potLeft)} carries over',
          tone: WinnerBannerTone.info,
        );
      }
      return WinnerBanner(
        title: '${r.winner} wins ${TableTheme.formatMoney(r.received)}',
        subtitle: r.wholePot
            ? 'Takes the whole pot — nobody bet'
            : 'Pot left ${TableTheme.formatMoney(r.potLeft)}',
      );
    }

    return TurnBanner(
      actor: state.actorId ?? 'the table',
      isYourTurn: widget.controller.humanTurn,
      label: widget.controller.humanTurn
          ? 'Your turn'
          : '${state.actorId} is thinking…',
      trailing: isBotTurn
          ? AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, _) => Opacity(
                opacity: _pulseAnimation.value,
                child: const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: TableTheme.brass,
                  ),
                ),
              ),
            )
          : null,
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

/// Bottom wood rail: the human's cards, hand rank, and stack.
class _HumanRail extends StatelessWidget {
  const _HumanRail({required this.controller, required this.faceDown});

  final GameController controller;
  final bool faceDown;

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
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      decoration: const BoxDecoration(
        color: TableTheme.wood,
        border: Border(top: BorderSide(color: TableTheme.woodLight)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cardWidth = math.min(
            state.variant == GameVariant.threeCards ? 76.0 : 62.0,
            (constraints.maxWidth - 8 * cards.length) / cards.length,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('YOUR HAND', style: TableTheme.label),
                  const Spacer(),
                  if (handName != null && cards.isNotEmpty)
                    Text(
                      _handLabel(handName, state.variant, folded),
                      style: TableTheme.label.copyWith(
                        color: folded
                            ? TableTheme.secondaryText
                            : TableTheme.brass,
                        fontSize: 9,
                      ),
                      textAlign: TextAlign.right,
                    )
                  else if (satOut)
                    Text('SITTING OUT', style: TableTheme.label),
                ],
              ),
              if (cards.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final card in cards)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: (faceDown || (folded && !revealed))
                            ? CardBack(width: cardWidth)
                            : CardFace(card: card, width: cardWidth),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 6),
              Text(
                'STACK ${TableTheme.formatMoney(state.stacks[GameController.humanId] ?? 0)}'
                '${bet > 0 && !folded ? '  ·  BET ${TableTheme.formatMoney(bet)}' : ''}',
                style: TableTheme.label.copyWith(fontSize: 9),
                textAlign: TextAlign.center,
              ),
            ],
          );
        },
      ),
    );
  }

  static String _handLabel(String handName, GameVariant variant, bool folded) {
    final hand = handName
        .replaceAllMapped(
          RegExp(r'([a-z])([A-Z])'),
          (match) => '${match[1]} ${match[2]}',
        )
        .toUpperCase();
    if (folded) return 'FOLDED · $hand';
    if (variant == GameVariant.fiveCards && handName == 'highCard') {
      return 'NO PAIR · AUTO-FOLD';
    }
    return '$hand · ${variant == GameVariant.fiveCards ? 'QUALIFIES' : 'YOUR RANK'}';
  }
}

/// Fold / bet controls, deal button, or game-over exit.
class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.controller,
    required this.showPeek,
    required this.onPeek,
  });

  final GameController controller;
  final bool showPeek;
  final VoidCallback onPeek;

  @override
  Widget build(BuildContext context) {
    if (controller.gameOver) {
      return const _GameOverBar();
    }
    if (controller.roundOver) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: GalsuuButton(
          label: 'DEAL NEXT ROUND',
          onPressed: () {
            HapticFeedback.lightImpact();
            controller.nextRound();
          },
          expand: true,
        ),
      );
    }
    if (controller.humanTurn) {
      return _BetBar(
        controller: controller,
        showPeek: showPeek,
        onPeek: onPeek,
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: GalsuuButton(
        label: 'WAITING…',
        onPressed: null,
        kind: GalsuuButtonKind.secondary,
        expand: true,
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

const _quickBetMultipliers = [1, 2, 3];

class _BetBar extends StatefulWidget {
  const _BetBar({
    required this.controller,
    required this.showPeek,
    required this.onPeek,
  });

  final GameController controller;
  final bool showPeek;
  final VoidCallback onPeek;

  @override
  State<_BetBar> createState() => _BetBarState();
}

class _BetBarState extends State<_BetBar> {
  int _selectedMultiple = 1;
  bool _allIn = false;

  List<int> get _legalBetAmounts => [
    for (final a in widget.controller.legalActions)
      if (a is BetAction) a.amount,
  ];

  int get _minBet => _legalBetAmounts.isEmpty ? 0 : _legalBetAmounts.first;
  int get _maxBet => _legalBetAmounts.isEmpty ? 0 : _legalBetAmounts.last;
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

  int _amountFromMultiple(int multiple) =>
      _snapToLegal(widget.controller.ante * multiple);

  int get _amountNow =>
      _allIn ? _maxBet : _amountFromMultiple(_selectedMultiple);

  void _selectMultiple(int multiple) {
    setState(() {
      _selectedMultiple = multiple;
      _allIn = false;
    });
  }

  void _selectAllIn() {
    setState(() => _allIn = true);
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
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'NO PAIR · AUTO-FOLD',
                          style: TableTheme.label.copyWith(
                            color: TableTheme.secondaryText,
                          ),
                        ),
                      ),
                      GalsuuButton(
                        label: 'FOLD',
                        kind: GalsuuButtonKind.danger,
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          widget.controller.playAction(const FoldAction());
                        },
                      ),
                    ],
                  ),
                  if (widget.showPeek) ...[
                    const SizedBox(height: 8),
                    GalsuuButton(
                      label: 'PEEK AT CARDS',
                      kind: GalsuuButtonKind.secondary,
                      onPressed: widget.onPeek,
                      expand: true,
                    ),
                  ],
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      GalsuuButton(
                        label: 'FOLD',
                        kind: GalsuuButtonKind.danger,
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          widget.controller.playAction(const FoldAction());
                        },
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              TableTheme.formatMoney(_amountNow),
                              style: TableTheme.money.copyWith(
                                color: TableTheme.brass,
                                fontSize: 20,
                              ),
                            ),
                            Text(
                              'BET · MIN ${TableTheme.formatMoney(_minBet)} · '
                              'MAX ${TableTheme.formatMoney(_maxBet)}',
                              style: TableTheme.label.copyWith(fontSize: 8),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      GalsuuButton(label: 'BET', onPressed: _bet),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final multiple in _quickBetMultipliers)
                        Expanded(
                          child: _QuickBetChip(
                            label: '×$multiple',
                            selected: !_allIn && _selectedMultiple == multiple,
                            onTap: () => _selectMultiple(multiple),
                          ),
                        ),
                      Expanded(
                        child: _QuickBetChip(
                          label: 'ALL-IN',
                          selected: _allIn,
                          onTap: _maxBet > _minBet ? _selectAllIn : null,
                        ),
                      ),
                    ],
                  ),
                  if (widget.showPeek) ...[
                    const SizedBox(height: 8),
                    GalsuuButton(
                      label: 'PEEK AT CARDS',
                      kind: GalsuuButtonKind.secondary,
                      onPressed: widget.onPeek,
                      expand: true,
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _QuickBetChip extends StatelessWidget {
  const _QuickBetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 3),
    child: Material(
      color: selected ? TableTheme.brass : TableTheme.ink,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: TableTheme.feltMuted),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            label,
            style: TableTheme.label.copyWith(
              color: selected ? TableTheme.ink : TableTheme.cream,
              fontSize: 9,
            ),
          ),
        ),
      ),
    ),
  );
}

class _GameOverBar extends StatelessWidget {
  const _GameOverBar();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: GalsuuButton(
        label: 'BACK TO HOME',
        kind: GalsuuButtonKind.danger,
        onPressed: () => Navigator.of(context).pop(),
        expand: true,
      ),
    );
  }
}
