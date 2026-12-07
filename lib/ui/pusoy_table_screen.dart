import 'package:flutter/material.dart' hide Card;
import 'package:galsuu_core/core.dart';

import '../game/pusoy_controller.dart';
import 'card_face.dart';
import 'galsuu_components.dart';
import 'table_theme.dart';
import 'tables/tables.dart';

class PusoyTableScreen extends StatefulWidget {
  const PusoyTableScreen({
    super.key,
    required this.controller,
    this.walletBalance = 1000,
  });

  final PusoyController controller;
  final int walletBalance;

  @override
  State<PusoyTableScreen> createState() => _PusoyTableScreenState();
}

class _PusoyTableScreenState extends State<PusoyTableScreen> {
  PusoyRow _selectedRow = PusoyRow.back;

  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final state = widget.controller.state;
      return Scaffold(
        backgroundColor: TableTheme.ink,
        body: SafeArea(
          child: Column(
            children: [
              _PusoyTopBar(
                controller: widget.controller,
                walletBalance: widget.walletBalance,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: state.matchComplete
                    ? WinnerBanner(
                        title: '${_leader(state).toUpperCase()} WINS THE MATCH',
                        subtitle: 'Final round ${state.roundNumber} of ${state.config.rounds}',
                      )
                    : state.roundComplete
                    ? WinnerBanner(
                        title: 'ROUND ${state.roundNumber} COMPLETE',
                        subtitle: 'Tap NEXT ROUND to continue',
                        tone: WinnerBannerTone.info,
                      )
                    : TurnBanner(
                        actor: 'the table',
                        isYourTurn: true,
                        label: 'ARRANGE YOUR HAND',
                        subtitle: 'Front 3 · Middle 5 · Back 5',
                      ),
              ),
              Expanded(
                child: ShowdownReveal(
                  seats: state.roundComplete
                      ? [for (final id in state.playerIds) id]
                      : const <String>[],
                  step: const Duration(milliseconds: 700),
                  builder: (shown, highlighted) {
                    return SeatRing(
                      height: null,
                      compact: true,
                      seats: [
                        for (final id in state.playerIds)
                          SeatInfo(
                            id: id,
                            name: id == 'you' ? 'You' : id.toUpperCase(),
                            initials: id == 'you' ? 'KT' : null,
                            dealer: id == state.playerIds[state.selectedSeat],
                            active: !state.roundComplete && id == 'you',
                            highlighted: highlighted == id,
                            handLabel: shown.contains(id)
                                ? (state.arrangements[id]?.backResult.rank.name
                                            .toUpperCase() ??
                                        'NATURAL')
                                : null,
                            status: state.arrangements.containsKey(id)
                                ? 'Ready'
                                : state.naturals[id] != null
                                ? 'Natural'
                                : 'Arranging',
                          ),
                      ],
                      center: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 12,
                        ),
                        child: state.roundComplete
                            ? _ShowdownTable(controller: widget.controller)
                            : _ArrangementTable(
                                controller: widget.controller,
                                selectedRow: _selectedRow,
                                onSelectRow: (row) =>
                                    setState(() => _selectedRow = row),
                              ),
                      ),
                    );
                  },
                ),
              ),
              _PusoyActions(controller: widget.controller),
            ],
          ),
        ),
      );
    },
  );
}

String _leader(PusoyMatchState state) {
  final entries = state.totalPoints.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return entries.isEmpty ? 'Nobody' : entries.first.key;
}

class _PusoyTopBar extends StatelessWidget {
  const _PusoyTopBar({required this.controller, required this.walletBalance});

  final PusoyController controller;
  final int walletBalance;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    return Padding(
      padding: const EdgeInsets.fromLTRB(5, 2, 10, 4),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Leave table',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded),
            color: TableTheme.cream,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'PUSOY · ROUND ${state.roundNumber} / ${state.config.rounds}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TableTheme.label.copyWith(
                    color: TableTheme.brass,
                    fontSize: 9,
                  ),
                ),
                Text(
                  state.roundComplete
                      ? (state.matchComplete ? 'Match result' : 'Showdown')
                      : 'Arrange your 13 cards',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TableTheme.display.copyWith(fontSize: 17),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Match standings',
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => _StandingsDialog(controller: controller),
            ),
            icon: const Icon(Icons.emoji_events_outlined),
            color: TableTheme.brass,
          ),
          MoneyPill(balance: walletBalance),
        ],
      ),
    );
  }
}

class _StandingsDialog extends StatelessWidget {
  const _StandingsDialog({required this.controller});

  final PusoyController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    return AlertDialog(
      backgroundColor: TableTheme.woodDark,
      title: Text('MATCH STANDINGS', style: TableTheme.label),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final id in state.playerIds)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    child: Text(_playerName(id), style: TableTheme.body),
                  ),
                  Text(
                    '${state.totalPoints[id] ?? 0} pts',
                    style: TableTheme.money.copyWith(color: TableTheme.brass),
                  ),
                ],
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('CLOSE'),
        ),
      ],
    );
  }
}

class _ArrangementTable extends StatelessWidget {
  const _ArrangementTable({
    required this.controller,
    required this.selectedRow,
    required this.onSelectRow,
  });

  final PusoyController controller;
  final PusoyRow selectedRow;
  final ValueChanged<PusoyRow> onSelectRow;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _RoundMarker(controller: controller),
          const SizedBox(height: 8),
          if (controller.arrangementTimeRemaining != null)
            _ArrangementTimer(controller: controller),
          const SizedBox(height: 9),
          _ArrangementSeats(controller: controller),
          if (controller.isArranging) ...[
            const SizedBox(height: 9),
            _RowPanel(
              row: PusoyRow.front,
              label: 'FRONT',
              cards: controller.front,
              selected: selectedRow == PusoyRow.front,
              onTap: () => onSelectRow(PusoyRow.front),
              onCardDropped: controller.assign,
            ),
            _RowPanel(
              row: PusoyRow.middle,
              label: 'MIDDLE',
              cards: controller.middle,
              selected: selectedRow == PusoyRow.middle,
              onTap: () => onSelectRow(PusoyRow.middle),
              onCardDropped: controller.assign,
            ),
            _RowPanel(
              row: PusoyRow.back,
              label: 'BACK',
              cards: controller.back,
              selected: selectedRow == PusoyRow.back,
              onTap: () => onSelectRow(PusoyRow.back),
              onCardDropped: controller.assign,
            ),
            const SizedBox(height: 2),
            _ArrangementValidity(controller: controller),
          ],
          const SizedBox(height: 9),
          _HumanHand(controller: controller, selectedRow: selectedRow),
        ],
      ),
    );
  }
}

class _RoundMarker extends StatelessWidget {
  const _RoundMarker({required this.controller});

  final PusoyController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: TableTheme.ink.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: TableTheme.brass.withValues(alpha: 0.8)),
      ),
      child: Text(
        'ROUND ${state.roundNumber} / ${state.config.rounds}'
        '${state.bankerId == 'you' ? '  ·  BANKER' : ''}',
        style: TableTheme.label.copyWith(color: TableTheme.cream, fontSize: 9),
      ),
    );
  }
}

class _ArrangementSeats extends StatelessWidget {
  const _ArrangementSeats({required this.controller});

  final PusoyController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 6) / 2;
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 5,
          children: [
            for (var index = 0; index < state.playerIds.length; index++)
              SizedBox(
                width: width,
                child: _ArrangementSeat(
                  id: state.playerIds[index],
                  points: state.totalPoints[state.playerIds[index]] ?? 0,
                  isBanker: index == state.bankerIndex,
                  isYou: state.playerIds[index] == 'you',
                  isArranging: controller.isArranging,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ArrangementSeat extends StatelessWidget {
  const _ArrangementSeat({
    required this.id,
    required this.points,
    required this.isBanker,
    required this.isYou,
    required this.isArranging,
  });

  final String id;
  final int points;
  final bool isBanker;
  final bool isYou;
  final bool isArranging;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
    decoration: BoxDecoration(
      color: TableTheme.ink.withValues(alpha: 0.72),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: isBanker
            ? TableTheme.brass
            : TableTheme.cream.withValues(alpha: 0.2),
      ),
    ),
    child: Row(
      children: [
        CircleAvatar(
          radius: 11,
          backgroundColor: isYou ? TableTheme.brass : TableTheme.wood,
          child: Text(
            _playerInitials(id),
            style: const TextStyle(
              color: TableTheme.cream,
              fontSize: 8,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_playerName(id)}${isBanker ? ' · B' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TableTheme.label.copyWith(
                  color: isYou ? TableTheme.brass : TableTheme.cream,
                  fontSize: 8,
                ),
              ),
              Text(
                isArranging && !isYou ? '13 CARDS HIDDEN' : '$points MATCH PTS',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TableTheme.secondary.copyWith(fontSize: 8),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ShowdownTable extends StatelessWidget {
  const _ShowdownTable({required this.controller});

  final PusoyController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final youIndex = state.playerIds.indexOf('you');
    final topId = state.playerIds[(youIndex + 2) % state.playerIds.length];
    final leftId = state.playerIds[(youIndex + 3) % state.playerIds.length];
    final rightId = state.playerIds[(youIndex + 1) % state.playerIds.length];
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _RoundMarker(controller: controller),
            const SizedBox(height: 7),
            if (state.naturals.values.any((value) => value != null))
              _NaturalBanner(controller: controller),
            _ResultPlayerPanel(
              controller: controller,
              playerId: topId,
              cardWidth: 23,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _ResultPlayerPanel(
                      controller: controller,
                      playerId: leftId,
                      compact: true,
                      cardWidth: 17,
                    ),
                  ),
                  Container(
                    width: 40,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    decoration: BoxDecoration(
                      color: TableTheme.ink.withValues(alpha: 0.82),
                      shape: BoxShape.circle,
                      border: Border.all(color: TableTheme.brass),
                    ),
                    child: Text(
                      '${state.roundNumber}/${state.config.rounds}',
                      textAlign: TextAlign.center,
                      style: TableTheme.label.copyWith(
                        color: TableTheme.brass,
                        fontSize: 8,
                      ),
                    ),
                  ),
                  Expanded(
                    child: _ResultPlayerPanel(
                      controller: controller,
                      playerId: rightId,
                      compact: true,
                      cardWidth: 17,
                    ),
                  ),
                ],
              ),
            ),
            _ResultPlayerPanel(
              controller: controller,
              playerId: 'you',
              cardWidth: 23,
            ),
            const SizedBox(height: 8),
            _RoundTotals(controller: controller),
          ],
        ),
      ),
    );
  }
}

class _ResultPlayerPanel extends StatelessWidget {
  const _ResultPlayerPanel({
    required this.controller,
    required this.playerId,
    required this.cardWidth,
    this.compact = false,
  });

  final PusoyController controller;
  final String playerId;
  final double cardWidth;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final arrangement = state.arrangements[playerId];
    final natural = state.naturals[playerId];
    final total = state.totalPoints[playerId] ?? 0;
    final round = state.roundPoints[playerId] ?? 0;
    final banker = state.bankerId == playerId;
    final roundMoney = round * state.config.ante;
    final totalMoney = total * state.config.ante;
    final panel = Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: EdgeInsets.all(compact ? 5 : 7),
      decoration: BoxDecoration(
        color: TableTheme.ink.withValues(alpha: 0.76),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: banker
              ? TableTheme.brass
              : TableTheme.cream.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: compact ? 10 : 12,
                backgroundColor: playerId == 'you'
                    ? TableTheme.brass
                    : TableTheme.wood,
                child: Text(
                  _playerInitials(playerId),
                  style: TextStyle(
                    color: TableTheme.cream,
                    fontSize: compact ? 7 : 8,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  '${_playerName(playerId)}${banker ? ' · B' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TableTheme.label.copyWith(
                    color: playerId == 'you'
                        ? TableTheme.brass
                        : TableTheme.cream,
                    fontSize: compact ? 8 : 9,
                  ),
                ),
              ),
              if (!compact)
                Text(
                  '${TableTheme.formatMoney(roundMoney)}  ·  '
                  '${TableTheme.formatMoney(totalMoney)}',
                  style: TableTheme.money.copyWith(
                    color: roundMoney < 0
                        ? TableTheme.danger
                        : TableTheme.brass,
                    fontSize: 9,
                  ),
                ),
            ],
          ),
          if (arrangement != null) ...[
            const SizedBox(height: 4),
            for (final row in PusoyRow.values)
              _ResultRow(
                controller: controller,
                playerId: playerId,
                arrangement: arrangement,
                row: row,
                cardWidth: cardWidth,
                compact: compact,
              ),
            if (arrangement.isFoul)
              Text(
                'FOUL · −6 POINTS PER OPPONENT',
                style: TableTheme.label.copyWith(
                  color: TableTheme.danger,
                  fontSize: 7,
                ),
              ),
          ] else if (natural != null) ...[
            const SizedBox(height: 4),
            Text(
              '${_titleCase(natural.type.name)} · ${natural.points} PTS / OPPONENT',
              style: TableTheme.label.copyWith(
                color: TableTheme.brass,
                fontSize: compact ? 7 : 8,
              ),
            ),
          ] else ...[
            const SizedBox(height: 4),
            Text(
              'NO ARRANGEMENT · ROUND CLOSED BY NATURAL',
              style: TableTheme.secondary.copyWith(fontSize: 7),
            ),
          ],
          if (compact)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                'ROUND ${TableTheme.formatMoney(roundMoney)}  ·  '
                'TOTAL ${TableTheme.formatMoney(totalMoney)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TableTheme.money.copyWith(
                  color: roundMoney < 0 ? TableTheme.danger : TableTheme.brass,
                  fontSize: 7,
                ),
              ),
            ),
        ],
      ),
    );
    return panel;
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.controller,
    required this.playerId,
    required this.arrangement,
    required this.row,
    required this.cardWidth,
    required this.compact,
  });

  final PusoyController controller;
  final String playerId;
  final PusoyArrangement arrangement;
  final PusoyRow row;
  final double cardWidth;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cards = switch (row) {
      PusoyRow.front => arrangement.front,
      PusoyRow.middle => arrangement.middle,
      PusoyRow.back => arrangement.back,
    };
    final rank = switch (row) {
      PusoyRow.front => arrangement.frontResult.rank.name,
      PusoyRow.middle => arrangement.middleResult.rank.name,
      PusoyRow.back => arrangement.backResult.rank.name,
    };
    final score = _rowScore(controller.state, playerId, row);
    final label = switch (row) {
      PusoyRow.front => 'FRONT',
      PusoyRow.middle => 'MIDDLE',
      PusoyRow.back => 'BACK',
    };
    if (compact) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TableTheme.label.copyWith(fontSize: 6),
                  ),
                ),
                _RowScoreBadge(score: score),
              ],
            ),
            const SizedBox(height: 1),
            Wrap(
              spacing: 1,
              children: [
                for (final card in cards)
                  CardFace(card: card, width: cardWidth),
              ],
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        children: [
          SizedBox(
            width: 50,
            child: Text(label, style: TableTheme.label.copyWith(fontSize: 7)),
          ),
          Expanded(
            child: Row(
              children: [
                for (final card in cards)
                  Padding(
                    padding: const EdgeInsets.only(right: 2),
                    child: CardFace(card: card, width: cardWidth),
                  ),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    _titleCase(rank),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TableTheme.secondary.copyWith(fontSize: 7),
                  ),
                ),
              ],
            ),
          ),
          _RowScoreBadge(score: score),
        ],
      ),
    );
  }
}

class _RowScoreBadge extends StatelessWidget {
  const _RowScoreBadge({required this.score});

  final int? score;

  @override
  Widget build(BuildContext context) {
    final color = score == null
        ? TableTheme.secondaryText
        : score! > 0
        ? TableTheme.win
        : score! < 0
        ? TableTheme.danger
        : TableTheme.secondaryText;
    final text = score == null
        ? '·'
        : score! > 0
        ? '+$score'
        : '$score';
    return Container(
      constraints: const BoxConstraints(minWidth: 22, minHeight: 18),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.75)),
      ),
      child: Text(
        text,
        style: TableTheme.money.copyWith(color: color, fontSize: 8),
      ),
    );
  }
}

class _RoundTotals extends StatelessWidget {
  const _RoundTotals({required this.controller});

  final PusoyController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final entries = state.roundPoints.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: TableTheme.ink.withValues(alpha: 0.76),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: TableTheme.brass.withValues(alpha: 0.65)),
      ),
      child: Column(
        children: [
          Text(
            state.matchComplete ? 'MATCH COMPLETE' : 'ROUND NET',
            style: TableTheme.label.copyWith(
              color: TableTheme.brass,
              fontSize: 8,
            ),
          ),
          const SizedBox(height: 3),
          for (final entry in entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 1),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _playerName(entry.key),
                      style: TableTheme.secondary.copyWith(fontSize: 8),
                    ),
                  ),
                  Text(
                    '${entry.value >= 0 ? '+' : ''}${entry.value} PTS',
                    style: TableTheme.money.copyWith(
                      color: entry.value < 0
                          ? TableTheme.danger
                          : TableTheme.cream,
                      fontSize: 8,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    TableTheme.formatMoney(entry.value * state.config.ante),
                    style: TableTheme.money.copyWith(
                      color: entry.value < 0
                          ? TableTheme.danger
                          : TableTheme.brass,
                      fontSize: 8,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

int? _rowScore(PusoyMatchState state, String playerId, PusoyRow row) {
  final arrangement = state.arrangements[playerId];
  if (arrangement == null) return null;
  if (arrangement.isFoul) return 0;
  var score = 0;
  for (final opponentId in state.playerIds) {
    if (opponentId == playerId) continue;
    final opponent = state.arrangements[opponentId];
    if (opponent == null || opponent.isFoul) continue;
    final comparison = switch (row) {
      PusoyRow.front => compareHand3(
        arrangement.frontResult,
        opponent.frontResult,
      ),
      PusoyRow.middle => compareHand5(
        arrangement.middleResult,
        opponent.middleResult,
      ),
      PusoyRow.back => compareHand5(
        arrangement.backResult,
        opponent.backResult,
      ),
    };
    if (comparison > 0) score++;
    if (comparison < 0) score--;
  }
  return score;
}

String _playerName(String id) =>
    id == 'you' ? 'YOU' : 'BOT ${id.replaceFirst('bot', '')}';

String _playerInitials(String id) =>
    id == 'you' ? 'Y' : id.replaceFirst('bot', 'B');

String _titleCase(String value) => value
    .replaceAllMapped(
      RegExp(r'([a-z])([A-Z])'),
      (match) => '${match[1]} ${match[2]}',
    )
    .toUpperCase();

class _ArrangementTimer extends StatelessWidget {
  const _ArrangementTimer({required this.controller});

  final PusoyController controller;

  @override
  Widget build(BuildContext context) {
    final remaining = controller.arrangementTimeRemaining!;
    final milliseconds = remaining.inMilliseconds;
    final total = controller.arrangementTimeout.inMilliseconds;
    final progress = (milliseconds / total).clamp(0, 1).toDouble();
    final seconds = (milliseconds / 1000).ceil();
    final urgent = seconds <= 10;
    final color = urgent ? TableTheme.danger : TableTheme.brass;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: TableTheme.ink,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 42,
            height: 42,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 4,
              backgroundColor: TableTheme.feltMuted,
              color: color,
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TIME LEFT',
                style: TableTheme.label.copyWith(
                  color: TableTheme.secondaryText,
                ),
              ),
              Text(
                '00:${seconds.toString().padLeft(2, '0')}',
                style: TableTheme.money.copyWith(color: color, fontSize: 20),
              ),
            ],
          ),
          const Spacer(),
          Text(
            controller.isArranging ? 'ARRANGING' : 'DEALT',
            maxLines: 1,
            style: TableTheme.label.copyWith(color: color, fontSize: 8),
          ),
        ],
      ),
    );
  }
}

class _NaturalBanner extends StatelessWidget {
  const _NaturalBanner({required this.controller});

  final PusoyController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final winner = controller.naturalWinner();
    final natural = winner == null ? null : state.naturals[winner];
    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: TableTheme.ink.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TableTheme.brass, width: 1),
      ),
      child: Text(
        winner == null
            ? 'NATURAL TIE'
            : '${_playerName(winner)} · ${_titleCase(natural!.type.name)} '
                  '· ${natural.points} POINTS PER OPPONENT',
        textAlign: TextAlign.center,
        style: TableTheme.label.copyWith(color: TableTheme.brass, fontSize: 8),
      ),
    );
  }
}

class _RowPanel extends StatelessWidget {
  const _RowPanel({
    required this.row,
    required this.label,
    required this.cards,
    required this.selected,
    required this.onTap,
    required this.onCardDropped,
  });

  final PusoyRow row;
  final String label;
  final List<Card> cards;
  final bool selected;
  final VoidCallback onTap;
  final void Function(Card card, PusoyRow row) onCardDropped;

  @override
  Widget build(BuildContext context) => DragTarget<Card>(
    onWillAcceptWithDetails: (_) => true,
    onAcceptWithDetails: (details) => onCardDropped(details.data, row),
    builder: (context, candidates, rejected) => GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.fromLTRB(7, 6, 7, 7),
        decoration: BoxDecoration(
          color: candidates.isNotEmpty || selected
              ? TableTheme.woodLight
              : TableTheme.ink.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: candidates.isNotEmpty || selected
                ? TableTheme.brass
                : TableTheme.cream.withValues(alpha: 0.18),
            width: candidates.isNotEmpty || selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  label,
                  style: TableTheme.label.copyWith(
                    color: selected ? TableTheme.brass : TableTheme.cream,
                    fontSize: 9,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  '${cards.length}/${row == PusoyRow.front ? 3 : 5}',
                  style: TableTheme.label.copyWith(fontSize: 8),
                ),
                const Spacer(),
                Text(
                  selected ? 'SELECTED · TAP A CARD' : 'TAP ROW TO SELECT',
                  style: TableTheme.label.copyWith(fontSize: 7),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 3,
              children: [
                for (final card in cards) CardFace(card: card, width: 30),
                for (
                  var index = cards.length;
                  index < (row == PusoyRow.front ? 3 : 5);
                  index++
                )
                  Container(
                    width: 30,
                    height: 42,
                    decoration: BoxDecoration(
                      color: TableTheme.cream.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(
                        color: TableTheme.brass.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _ArrangementValidity extends StatelessWidget {
  const _ArrangementValidity({required this.controller});

  final PusoyController controller;

  @override
  Widget build(BuildContext context) {
    final complete = controller.arrangementComplete;
    final foul = controller.humanFoul;
    final color = !complete
        ? TableTheme.secondaryText
        : foul
        ? TableTheme.danger
        : TableTheme.win;
    final label = !complete
        ? '${controller.unplacedCount} UNPLACED · COMPLETE ALL THREE ROWS'
        : foul
        ? 'FOUL · BACK MUST BEAT MIDDLE, MIDDLE MUST BEAT FRONT'
        : 'VALID · BACK ≥ MIDDLE ≥ FRONT';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: TableTheme.ink,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TableTheme.label.copyWith(color: color, fontSize: 9),
      ),
    );
  }
}

class _HumanHand extends StatelessWidget {
  const _HumanHand({required this.controller, required this.selectedRow});

  final PusoyController controller;
  final PusoyRow selectedRow;

  @override
  Widget build(BuildContext context) {
    final assigned = {
      ...controller.back,
      ...controller.middle,
      ...controller.front,
    }.toSet();
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: TableTheme.ink.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: TableTheme.cream.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            controller.isArranging
                ? 'YOUR HAND · ${controller.unplacedCount} UNPLACED'
                : 'YOUR HAND · 13 CARDS',
            style: TableTheme.label.copyWith(
              color: TableTheme.brass,
              fontSize: 9,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 6),
            child: Text(
              controller.isArranging
                  ? 'Tap a row, then tap a card. Drag cards to move them.'
                  : 'Start arranging or use auto-arrange to group your cards.',
              style: TableTheme.secondary.copyWith(fontSize: 8),
            ),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 3,
            runSpacing: 4,
            children: [
              for (final card in controller.humanHand)
                LongPressDraggable<Card>(
                  data: card,
                  dragAnchorStrategy: pointerDragAnchorStrategy,
                  feedback: Material(
                    color: Colors.transparent,
                    child: CardFace(card: card, width: 38, selected: true),
                  ),
                  childWhenDragging: CardFace(
                    card: card,
                    width: 34,
                    dimmed: true,
                  ),
                  child: GestureDetector(
                    onTap: controller.isArranging
                        ? () {
                            if (assigned.contains(card)) {
                              controller.unassign(card);
                            } else {
                              controller.assign(card, selectedRow);
                            }
                          }
                        : null,
                    child: CardFace(
                      card: card,
                      width: 34,
                      dimmed: assigned.contains(card),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PusoyActions extends StatelessWidget {
  const _PusoyActions({required this.controller});

  final PusoyController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.roundOver) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
        child: Row(
          children: [
            Expanded(
              child: GalsuuButton(
                label: 'LEAVE TABLE',
                kind: GalsuuButtonKind.secondary,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            if (!controller.matchOver) ...[
              const SizedBox(width: 8),
              Expanded(
                child: GalsuuButton(
                  label: 'NEXT ROUND',
                  onPressed: controller.nextRound,
                ),
              ),
            ],
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
      child: controller.isArranging
          ? Row(
              children: [
                Expanded(
                  child: GalsuuButton(
                    label: 'AUTO-ARRANGE',
                    kind: GalsuuButtonKind.secondary,
                    onPressed: controller.submitting
                        ? null
                        : controller.autoArrange,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: GalsuuButton(
                    label: 'CLEAR',
                    kind: GalsuuButtonKind.danger,
                    onPressed: controller.submitting
                        ? null
                        : controller.clearArrangement,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: GalsuuButton(
                    label: 'CONFIRM',
                    onPressed: controller.canSubmit ? controller.submit : null,
                  ),
                ),
              ],
            )
          : Row(
              children: [
                Expanded(
                  child: GalsuuButton(
                    label: 'AUTO-ARRANGE',
                    kind: GalsuuButtonKind.secondary,
                    onPressed: controller.autoArrange,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GalsuuButton(
                    label: 'START ARRANGING',
                    onPressed: controller.startArranging,
                  ),
                ),
              ],
            ),
    );
  }
}
