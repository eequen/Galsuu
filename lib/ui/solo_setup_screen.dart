import 'package:flutter/material.dart';
import 'package:galsuu_core/core.dart';

import '../game/game_controller.dart';
import '../game/holdem_controller.dart';
import '../game/pusoy_controller.dart';
import '../game/tongits_controller.dart';
import 'galsuu_components.dart';
import 'galsuu_game_mode.dart';
import 'holdem_table_screen.dart';
import 'pusoy_table_screen.dart';
import 'table_screen.dart';
import 'table_theme.dart';
import 'tables/table_audio.dart';
import 'tongits_table_screen.dart';

class SoloSetupScreen extends StatefulWidget {
  const SoloSetupScreen({
    super.key,
    required this.mode,
    required this.wallet,
    required this.offlineNet,
    this.tableAudio,
  });

  final GalsuuGameMode mode;
  final EconomyWallet wallet;
  final int offlineNet;
  final TableAudio? tableAudio;

  @override
  State<SoloSetupScreen> createState() => _SoloSetupScreenState();
}

class _SoloSetupScreenState extends State<SoloSetupScreen> {
  late int _players;
  int _ante = 2;
  int _pusoySeat = 0;
  int _botDelayMs = 900;

  @override
  void initState() {
    super.initState();
    _players = widget.mode.defaultPlayerCount;
  }

  bool get _fixedPlayerCount => widget.mode.hasFixedPlayerCount;
  int get _playerCount => _fixedPlayerCount ? widget.mode.maxPlayers : _players;
  int get _minimumBalance => EconomyConfig().tableEntryBalance(_ante);
  bool get _canStart => widget.wallet.balance >= _minimumBalance;

  void _startTable() {
    if (!_canStart) return;
    final stack = widget.wallet.balance < EconomyConfig().startingBalance
        ? widget.wallet.balance
        : EconomyConfig().startingBalance;
    final delay = Duration(milliseconds: _botDelayMs);
    final pacing = PacingConfig(botDelay: _botDelayMs);
    final Widget screen;
    switch (widget.mode) {
      case GalsuuGameMode.fiveCards:
      case GalsuuGameMode.threeCards:
        final controller = GameController(
          variant: widget.mode == GalsuuGameMode.fiveCards
              ? GameVariant.fiveCards
              : GameVariant.threeCards,
          playerCount: _playerCount,
          ante: _ante,
          initialStack: stack,
          botDelay: delay,
          pacing: pacing,
        )..start();
        screen = TableScreen(
          controller: controller,
          walletBalance: widget.wallet.balance,
        );
      case GalsuuGameMode.holdem:
        final controller = HoldemController(
          playerCount: _playerCount,
          ante: _ante,
          initialStack: stack,
          botDelay: delay,
          pacing: pacing,
        )..start();
        screen = HoldemTableScreen(
          controller: controller,
          walletBalance: widget.wallet.balance,
        );
      case GalsuuGameMode.tongits:
        final controller = TongitsController(
          ante: _ante,
          botDelay: delay,
          pacing: pacing,
        )..start();
        screen = TongitsTableScreen(
          controller: controller,
          walletBalance: widget.wallet.balance,
          audio: widget.tableAudio,
        );
      case GalsuuGameMode.pusoy:
        final controller = PusoyController(
          selectedSeat: _pusoySeat,
          ante: _ante,
          pacing: pacing,
        )..start();
        screen = PusoyTableScreen(
          controller: controller,
          walletBalance: widget.wallet.balance,
        );
    }
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TableTheme.feltDark,
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.arrow_back),
                            tooltip: 'Back to games',
                          ),
                          const Expanded(
                            child: Text(
                              'SOLO GAME SETUP',
                              style: TableTheme.label,
                            ),
                          ),
                          MoneyPill(balance: widget.wallet.balance),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Set your table.',
                        style: TableTheme.display.copyWith(fontSize: 30),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Choose a game, stakes, and bot pace before the deal.',
                        style: TableTheme.secondary.copyWith(fontSize: 13),
                      ),
                      const SizedBox(height: 24),
                      _SelectedGame(mode: widget.mode),
                      const SizedBox(height: 22),
                      if (!_fixedPlayerCount) ...[
                        _SectionLabel(
                          label: 'NUMBER OF PLAYERS',
                          trailing: '$_players',
                        ),
                        const SizedBox(height: 8),
                        _PlayerGrid(
                          count: widget.mode.maxPlayers - 1,
                          selected: _players,
                          onSelect: (value) => setState(() => _players = value),
                        ),
                        const SizedBox(height: 22),
                      ] else ...[
                        _SectionLabel(
                          label: 'NUMBER OF PLAYERS',
                          trailing: '$_playerCount · FIXED',
                        ),
                        const SizedBox(height: 22),
                      ],
                      if (widget.mode == GalsuuGameMode.pusoy) ...[
                        _SectionLabel(
                          label: 'YOUR SEAT',
                          trailing: 'SEAT ${_pusoySeat + 1}',
                        ),
                        const SizedBox(height: 8),
                        _OptionRow<int>(
                          values: const [0, 1, 2, 3],
                          selected: _pusoySeat,
                          label: (seat) => 'SEAT ${seat + 1}',
                          onSelect: (seat) => setState(() => _pusoySeat = seat),
                        ),
                        const SizedBox(height: 22),
                      ],
                      _SectionLabel(label: 'ANTE'),
                      const SizedBox(height: 8),
                      _OptionRow<int>(
                        values: const [2, 5, 10, 20],
                        selected: _ante,
                        label: (value) => '₱$value',
                        onSelect: (value) => setState(() => _ante = value),
                      ),
                      const SizedBox(height: 22),
                      if (widget.mode != GalsuuGameMode.pusoy) ...[
                        _SectionLabel(label: 'BOT PACE'),
                        const SizedBox(height: 8),
                        _OptionRow<int>(
                          values: const [1800, 900, 0],
                          selected: _botDelayMs,
                          label: (value) => switch (value) {
                            1800 => 'RELAXED',
                            900 => 'STANDARD',
                            _ => 'QUICK',
                          },
                          onSelect: (value) =>
                              setState(() => _botDelayMs = value),
                        ),
                        const SizedBox(height: 22),
                      ],
                      _OfflineEarningsMeter(net: widget.offlineNet),
                      if (!_canStart) ...[
                        const SizedBox(height: 14),
                        GalsuuPanel(
                          borderColor: TableTheme.danger,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.lock_outline,
                                color: TableTheme.danger,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'You need ${TableTheme.formatMoney(_minimumBalance)} to enter this table.',
                                  style: TableTheme.secondary.copyWith(
                                    color: TableTheme.cream,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: GalsuuButton(
                  label: 'START SOLO TABLE',
                  onPressed: _canStart ? _startTable : null,
                  expand: true,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _SelectedGame extends StatelessWidget {
  const _SelectedGame({required this.mode});

  final GalsuuGameMode mode;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: TableTheme.felt,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: TableTheme.brass),
    ),
    child: Row(
      children: [
        Icon(mode.icon, size: 26, color: TableTheme.brass),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                mode.label,
                style: TableTheme.display.copyWith(fontSize: 19),
              ),
              const SizedBox(height: 3),
              Text(
                mode.description.toUpperCase(),
                style: TableTheme.label.copyWith(fontSize: 8),
              ),
            ],
          ),
        ),
        const ActionTag(label: 'SOLO', tone: GalsuuButtonKind.primary),
      ],
    ),
  );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, this.trailing});

  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: TableTheme.label.copyWith(color: TableTheme.brass),
        ),
      ),
      if (trailing != null)
        Text(
          trailing!,
          style: TableTheme.label.copyWith(color: TableTheme.cream),
        ),
    ],
  );
}

class _PlayerGrid extends StatelessWidget {
  const _PlayerGrid({
    required this.count,
    required this.selected,
    required this.onSelect,
  });

  final int count;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (var value = 2; value <= count + 1; value++)
        _SelectableChip(
          label: '$value',
          selected: selected == value,
          onTap: () => onSelect(value),
        ),
    ],
  );
}

class _OptionRow<T> extends StatelessWidget {
  const _OptionRow({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelect,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: TableTheme.ink,
      border: Border.all(color: TableTheme.wood),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        for (final value in values)
          Expanded(
            child: _SelectableChip(
              label: label(value),
              selected: selected == value,
              onTap: () => onSelect(value),
            ),
          ),
      ],
    ),
  );
}

class _SelectableChip extends StatelessWidget {
  const _SelectableChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? TableTheme.brass : TableTheme.felt,
    borderRadius: BorderRadius.circular(9),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        constraints: const BoxConstraints(minWidth: 42, minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(
            color: selected ? TableTheme.brass : TableTheme.wood,
          ),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: TableTheme.label.copyWith(
            color: selected ? TableTheme.ink : TableTheme.cream,
            fontSize: 10,
          ),
        ),
      ),
    ),
  );
}

class _OfflineEarningsMeter extends StatelessWidget {
  const _OfflineEarningsMeter({required this.net});

  final int net;

  @override
  Widget build(BuildContext context) {
    final cap = EconomyConfig().offlineWinningsCap;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TableTheme.wood,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('OFFLINE EARNINGS TODAY', style: TableTheme.label),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${TableTheme.formatMoney(net)} / ${TableTheme.formatMoney(cap)}',
                  style: TableTheme.money.copyWith(fontSize: 12),
                ),
              ),
              SizedBox(
                width: 88,
                child: LinearProgressIndicator(
                  value: (net.clamp(0, cap) / cap).toDouble(),
                  backgroundColor: TableTheme.ink,
                  color: TableTheme.brass,
                  minHeight: 5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
