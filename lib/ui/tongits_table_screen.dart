import 'dart:async';

import 'package:flutter/material.dart' hide Card;
import 'package:galsuu_core/core.dart';

import '../game/tongits_controller.dart';
import 'card_face.dart';
import 'galsuu_components.dart';
import 'table_theme.dart';
import 'tables/tables.dart';

class TongitsTableScreen extends StatefulWidget {
  const TongitsTableScreen({
    super.key,
    required this.controller,
    this.walletBalance = 1000,
    this.audio,
  });

  final TongitsController controller;
  final int walletBalance;
  final TableAudio? audio;

  @override
  State<TongitsTableScreen> createState() => _TongitsTableScreenState();
}

class _TongitsTableScreenState extends State<TongitsTableScreen> {
  final Set<Card> _selected = {};
  late final TableAudio _audio;
  late final Future<void> _audioReady;
  late final bool _ownsAudio;
  List<Card>? _handOrder;
  List<Card>? _suggestionHand;
  List<List<Card>> _suggestions = const [];
  bool _showMeldSuggestions = false;
  bool _audioAvailable = true;
  bool _isShuffling = true;

  @override
  void initState() {
    super.initState();
    _audio = widget.audio ?? FreesoundTableAudio();
    _ownsAudio = widget.audio == null;
    _audioReady = _prepareAudio();
    unawaited(_playAudio(_audio.playShuffle));
  }

  @override
  void dispose() {
    if (_ownsAudio) unawaited(_disposeAudio());
    widget.controller.dispose();
    super.dispose();
  }

  Future<void> _prepareAudio() async {
    try {
      await _audio.preload();
    } catch (error, stackTrace) {
      _audioAvailable = false;
      _reportAudioError(error, stackTrace);
    }
  }

  Future<void> _playAudio(Future<void> Function() play) async {
    await _audioReady;
    if (!_audioAvailable) return;
    try {
      await play();
    } catch (error, stackTrace) {
      _reportAudioError(error, stackTrace);
    }
  }

  Future<void> _disposeAudio() async {
    try {
      await _audio.dispose();
    } catch (error, stackTrace) {
      _reportAudioError(error, stackTrace);
    }
  }

  void _reportAudioError(Object error, StackTrace stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'Tongits table audio',
      ),
    );
  }

  void _play(TongitsAction action) {
    widget.controller.playAction(action);
    setState(() {
      _selected.clear();
      _handOrder = null;
      _suggestionHand = null;
      _showMeldSuggestions = false;
    });
  }

  void _nextRound() {
    setState(() {
      _selected.clear();
      _handOrder = null;
      _suggestionHand = null;
      _showMeldSuggestions = false;
      _isShuffling = true;
    });
    unawaited(_playAudio(_audio.playShuffle));
    widget.controller.nextRound();
  }

  List<List<Card>> _suggestionsFor(List<Card> hand) {
    final previous = _suggestionHand;
    if (previous == null ||
        previous.length != hand.length ||
        !previous.toSet().containsAll(hand)) {
      _suggestionHand = List.of(hand);
      _suggestions = TongitsRules.suggestMelds(hand);
      _handOrder = null;
      _showMeldSuggestions = false;
    }
    return _suggestions;
  }

  void _arrangeHand(List<Card> hand) {
    setState(() {
      _handOrder = TongitsRules.sortByMeldPotential(hand);
      _selected.clear();
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final state = widget.controller.state;
      final humanHand = state.hands['you']!;
      final suggestions = _suggestionsFor(humanHand);
      final handOrder = _handOrder;
      final bool isArrangedHand;
      final List<Card> displayHand;
      if (handOrder != null &&
          handOrder.length == humanHand.length &&
          handOrder.toSet().containsAll(humanHand)) {
        isArrangedHand = true;
        displayHand = handOrder;
      } else {
        isArrangedHand = false;
        displayHand = humanHand;
      }
      final suggestedCards = _showMeldSuggestions
          ? suggestions.expand((meld) => meld).toSet()
          : const <Card>{};
      final title = switch (state.phase) {
        TongitsTurnPhase.initialDiscard => 'Discard a card.',
        TongitsTurnPhase.draw => 'Draw a card.',
        TongitsTurnPhase.meld => 'Meld, then sapaw.',
        TongitsTurnPhase.discard => 'Discard a card.',
        TongitsTurnPhase.response => 'Challenge or fold?',
        TongitsTurnPhase.finished => 'Round complete.',
      };
      final phaseIndex = switch (state.phase) {
        TongitsTurnPhase.initialDiscard => 0,
        TongitsTurnPhase.draw => 1,
        TongitsTurnPhase.meld || TongitsTurnPhase.discard => 2,
        TongitsTurnPhase.response => 3,
        TongitsTurnPhase.finished => 4,
      };
      final subtitle = state.isComplete
          ? '${state.result!.winnerId.toUpperCase()} wins · '
                '${state.result!.type.name}'
          : 'Stock ${state.stock.length} · '
                '${state.topDiscard == null ? 'No discard yet' : 'Top discard ${state.topDiscard!.shortName}'}';
      return Scaffold(
        backgroundColor: TableTheme.feltDark,
        body: SafeArea(
          child: Stack(
            children: [
              AbsorbPointer(
                absorbing: _isShuffling,
                child: Column(
                  children: [
                    GameTableHeader(
                      eyebrow: 'TONGITS · TABLE 3',
                      title: title,
                      subtitle: subtitle,
                      walletBalance: widget.walletBalance,
                      onLeave: () => Navigator.of(context).pop(),
                    ),
                    PhaseTracker(
                      steps: const ['Deal', 'Draw', 'Meld', 'Call', 'Result'],
                      activeIndex: phaseIndex,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: state.isComplete
                          ? WinnerBanner(
                              title:
                                  '${state.result!.winnerId.toUpperCase()} WINS',
                              subtitle:
                                  '${state.result!.type.name.toUpperCase()} · '
                                  '${TableTheme.formatMoney(state.result!.pointChanges['you'] ?? 0)} to you',
                            )
                          : TurnBanner(
                              actor: state.actorId ?? 'the table',
                              isYourTurn: state.actorId == 'you',
                              subtitle:
                                  '${state.phase.name.toUpperCase()} · '
                                  '${state.stock.length} cards in stock',
                            ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _TongitsSeatRing(controller: widget.controller),
                            const SizedBox(height: 12),
                            _MeldArea(state: state),
                            const SizedBox(height: 12),
                            _YourHand(
                              state: state,
                              hand: displayHand,
                              melds: suggestions,
                              isArranged: isArrangedHand,
                              selected: _selected,
                              suggestedCards: suggestedCards,
                              suggestionCount: suggestions.length,
                              suggestionCardCount: suggestions.fold<int>(
                                0,
                                (count, meld) => count + meld.length,
                              ),
                              onArrange: () => _arrangeHand(humanHand),
                              onAutoMeld: () => setState(
                                () => _showMeldSuggestions =
                                    !_showMeldSuggestions,
                              ),
                              onCardTap: (card) => setState(() {
                                if (!_selected.add(card)) {
                                  _selected.remove(card);
                                }
                              }),
                            ),
                            if (state.isComplete) ...[
                              const SizedBox(height: 12),
                              _RoundResult(state: state),
                            ],
                          ],
                        ),
                      ),
                    ),
                    _TongitsActions(
                      controller: widget.controller,
                      selected: _selected,
                      onPlay: _play,
                      onNextRound: _nextRound,
                    ),
                  ],
                ),
              ),
              if (widget.controller.humanChallenge)
                Positioned.fill(
                  child: ColoredBox(
                    color: TableTheme.feltDark.withValues(alpha: 0.96),
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: _ChallengeSheet(
                          controller: widget.controller,
                          onFold: () => _play(
                            const TongitsDrawResponse(challenge: false),
                          ),
                          onChallenge: () =>
                              _play(const TongitsDrawResponse(challenge: true)),
                        ),
                      ),
                    ),
                  ),
                ),
              if (_isShuffling)
                RiffleShuffleOverlay(
                  onDeal: () => unawaited(_playAudio(_audio.playDeal)),
                  onComplete: () {
                    if (mounted) {
                      setState(() => _isShuffling = false);
                    }
                  },
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// Three seats around a felt; stock and discard pile sit in the middle.
class _TongitsSeatRing extends StatelessWidget {
  const _TongitsSeatRing({required this.controller});

  final TongitsController controller;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final dealerId = state.playerIds[state.dealerIndex];
    final revealOrder = state.isComplete
        ? [for (final id in state.playerIds) id]
        : const <String>[];
    return ShowdownReveal(
      seats: revealOrder,
      step: controller.pacing.reveal,
      builder: (shown, highlighted) {
        final seats = [
          for (final id in state.playerIds)
            SeatInfo(
              id: id,
              name: id == 'you' ? 'You' : id.toUpperCase(),
              initials: id == 'you' ? 'KT' : null,
              stack: null,
              active: !state.isComplete && state.actorId == id,
              dealer: id == dealerId,
              highlighted: highlighted == id,
              handLabel: shown.contains(id)
                  ? id == state.result?.winnerId
                        ? 'TONGITS WINNER'
                        : '${state.result?.deadwood[id] ?? 0} PTS'
                  : null,
              status: id == 'you'
                  ? null
                  : '${state.hands[id]?.length ?? 0} cards · '
                        '${state.melds.where((meld) => meld.ownerId == id).length} melds',
              miniHand: shown.contains(id)
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final card
                            in (state.hands[id] ?? const <Card>[]).take(5))
                          CardFace(card: card, width: 14),
                      ],
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CardBack(width: 20),
                        const SizedBox(width: 2),
                        Text(
                          '${state.hands[id]?.length ?? 0}',
                          style: TableTheme.label.copyWith(fontSize: 9),
                        ),
                      ],
                    ),
            ),
        ];
        return SeatRing(
          seats: seats,
          center: _DiscardArea(state: state),
          height: 230,
        );
      },
    );
  }
}

class _DiscardArea extends StatelessWidget {
  const _DiscardArea({required this.state});

  final TongitsGameState state;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: TableTheme.felt,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: TableTheme.turnGold.withValues(alpha: 0.6)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'STOCK · ${state.stock.length} LEFT',
                style: const TextStyle(
                  color: TableTheme.turnGold,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                state.actorId == null
                    ? 'Round complete'
                    : '${state.actorId == 'you' ? 'Your' : '${state.actorId}’s'} '
                          '${state.phase.name.toUpperCase()} turn',
                style: const TextStyle(color: TableTheme.chipInk),
              ),
            ],
          ),
        ),
        const CardBack(width: 42),
        const SizedBox(width: 12),
        if (state.topDiscard != null)
          CardFace(card: state.topDiscard!, width: 42)
        else
          Container(
            width: 42,
            height: 59,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: TableTheme.turnGold),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text('—'),
          ),
      ],
    ),
  );
}

class _MeldArea extends StatelessWidget {
  const _MeldArea({required this.state});

  final TongitsGameState state;

  @override
  Widget build(BuildContext context) {
    if (state.melds.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: Text(
          'No exposed melds yet',
          textAlign: TextAlign.center,
          style: TextStyle(color: TableTheme.chipInk),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'EXPOSED MELDS',
          style: TextStyle(
            color: TableTheme.turnGold,
            letterSpacing: 1.5,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        for (final meld in state.melds)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: TableTheme.woodDark,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 42,
                  child: Text(
                    meld.ownerId,
                    style: const TextStyle(
                      color: TableTheme.turnGold,
                      fontSize: 11,
                    ),
                  ),
                ),
                for (final card in meld.cards)
                  Padding(
                    padding: const EdgeInsets.only(right: 3),
                    child: CardFace(card: card, width: 31),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _YourHand extends StatelessWidget {
  const _YourHand({
    required this.state,
    required this.hand,
    required this.melds,
    required this.isArranged,
    required this.selected,
    required this.suggestedCards,
    required this.suggestionCount,
    required this.suggestionCardCount,
    required this.onArrange,
    required this.onAutoMeld,
    required this.onCardTap,
  });

  final TongitsGameState state;
  final List<Card> hand;
  final List<List<Card>> melds;
  final bool isArranged;
  final Set<Card> selected;
  final Set<Card> suggestedCards;
  final int suggestionCount;
  final int suggestionCardCount;
  final VoidCallback onArrange;
  final VoidCallback onAutoMeld;
  final ValueChanged<Card> onCardTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('tongits-hand'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: TableTheme.woodDark,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'YOUR HAND · ${hand.length} CARDS · DEADWOOD ${state.deadwoodFor('you')}',
            style: const TextStyle(
              color: TableTheme.chipInk,
              fontSize: 12,
              letterSpacing: 0.7,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              OutlinedButton.icon(
                onPressed: onArrange,
                icon: const Icon(Icons.sort, size: 15),
                label: const Text('ARRANGE'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  textStyle: TableTheme.label.copyWith(fontSize: 8),
                  side: BorderSide(
                    color: TableTheme.brass.withValues(alpha: 0.7),
                  ),
                  foregroundColor: TableTheme.cream,
                ),
              ),
              OutlinedButton.icon(
                onPressed: suggestionCount == 0 ? null : onAutoMeld,
                icon: const Icon(Icons.auto_awesome, size: 14),
                label: const Text('AUTO-MELD'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  textStyle: TableTheme.label.copyWith(fontSize: 8),
                  side: BorderSide(
                    color: TableTheme.brass.withValues(alpha: 0.7),
                  ),
                  foregroundColor: TableTheme.cream,
                ),
              ),
              if (suggestedCards.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'SUGGESTED MELDS · $suggestionCount GROUPS · '
                    '$suggestionCardCount CARDS',
                    style: TableTheme.label.copyWith(
                      color: TableTheme.brass,
                      fontSize: 8,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var index = 0; index < hand.length; index++) ...[
                  SizedBox(
                    width: index == hand.length - 1 ? 48 : 26,
                    height: 72,
                    child: OverflowBox(
                      alignment: Alignment.centerLeft,
                      minWidth: 48,
                      maxWidth: 48,
                      minHeight: 67.2,
                      maxHeight: 67.2,
                      child: GestureDetector(
                        onTap: () => onCardTap(hand[index]),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 100),
                          transform: Matrix4.translationValues(
                            0,
                            selected.contains(hand[index]) ? -8 : 0,
                            0,
                          ),
                          decoration: BoxDecoration(
                            border: selected.contains(hand[index])
                                ? Border.all(
                                    color: TableTheme.turnGold,
                                    width: 2,
                                  )
                                : null,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: CardFace(
                            card: hand[index],
                            width: 48,
                            winning: suggestedCards.contains(hand[index]),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (isArranged &&
                      index < hand.length - 1 &&
                      melds.any((meld) => meld.last == hand[index]))
                    const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundResult extends StatelessWidget {
  const _RoundResult({required this.state});

  final TongitsGameState state;

  @override
  Widget build(BuildContext context) {
    final result = state.result!;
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
            '${result.winnerId.toUpperCase()} WINS · ${result.type.name.toUpperCase()}',
            style: const TextStyle(
              color: TableTheme.turnGold,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          for (final id in state.playerIds)
            Text(
              '$id · deadwood ${result.deadwood[id]} · '
              '${result.pointChanges[id]! >= 0 ? '+' : ''}${result.pointChanges[id]}',
              style: const TextStyle(color: TableTheme.chipInk),
            ),
        ],
      ),
    );
  }
}

class _ChallengeSheet extends StatelessWidget {
  const _ChallengeSheet({
    required this.controller,
    required this.onFold,
    required this.onChallenge,
  });

  final TongitsController controller;
  final VoidCallback onFold;
  final VoidCallback onChallenge;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final remaining = controller.challengeTimeRemaining ?? Duration.zero;
    final total = controller.challengeTimeout.inMilliseconds;
    final milliseconds = remaining.inMilliseconds;
    final progress = (milliseconds / total).clamp(0, 1).toDouble();
    final seconds = (milliseconds / 1000).ceil();
    final color = seconds <= 3 ? TableTheme.danger : TableTheme.brass;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: TableTheme.ink,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: TableTheme.brass, width: 2),
          boxShadow: const [
            BoxShadow(color: TableTheme.cardShadow, blurRadius: 24),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'DRAW CALLED',
              style: TableTheme.label.copyWith(
                color: TableTheme.brass,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${state.drawCaller?.toUpperCase() ?? 'OPPONENT'} CALLS A DRAW',
              textAlign: TextAlign.center,
              style: TableTheme.display.copyWith(fontSize: 24),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: 80,
              height: 80,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 6,
                      backgroundColor: TableTheme.feltMuted,
                      color: color,
                    ),
                  ),
                  Text(
                    '$seconds',
                    style: TableTheme.money.copyWith(
                      color: color,
                      fontSize: 26,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: TableTheme.feltDark,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    'YOUR DEADWOOD',
                    style: TableTheme.label.copyWith(
                      color: TableTheme.secondaryText,
                    ),
                  ),
                  Text(
                    '${state.deadwoodFor(TongitsController.humanId)} PTS',
                    style: TableTheme.money.copyWith(
                      color: TableTheme.cream,
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'CALLER · ?? PTS',
                    style: TableTheme.label.copyWith(
                      color: TableTheme.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Challenge to compare deadwood, or fold and accept the call.',
              textAlign: TextAlign.center,
              style: TableTheme.secondary.copyWith(fontSize: 12),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: GalsuuButton(
                    label: 'FOLD',
                    kind: GalsuuButtonKind.danger,
                    onPressed: onFold,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GalsuuButton(
                    label: 'CHALLENGE',
                    onPressed: onChallenge,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TongitsActions extends StatelessWidget {
  const _TongitsActions({
    required this.controller,
    required this.selected,
    required this.onPlay,
    required this.onNextRound,
  });

  final TongitsController controller;
  final Set<Card> selected;
  final ValueChanged<TongitsAction> onPlay;
  final VoidCallback onNextRound;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    if (controller.humanChallenge) return const SizedBox.shrink();
    if (state.isComplete) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: onNextRound,
            child: const Text('PLAY ANOTHER ROUND'),
          ),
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

    final actions = controller.legalActions;
    final selectedCards = selected.toList();
    final buttons = <Widget>[];
    if (state.phase == TongitsTurnPhase.response) {
      buttons.add(
        _ActionButton(
          label: 'FOLD · ACCEPT CALL',
          onPressed: () => onPlay(const TongitsDrawResponse(challenge: false)),
        ),
      );
      buttons.add(
        _ActionButton(
          label: 'CHALLENGE',
          onPressed: () => onPlay(const TongitsDrawResponse(challenge: true)),
        ),
      );
    } else {
      for (final action in actions) {
        if (action is TongitsDrawStock) {
          buttons.add(
            _ActionButton(
              label: 'DRAW FROM STOCK',
              onPressed: () => onPlay(action),
            ),
          );
        } else if (action is TongitsTakeDiscardMeld) {
          buttons.add(
            _ActionButton(
              label:
                  'TAKE DISCARD · ${action.meld.map((card) => card.shortName).join(' ')}',
              onPressed: () => onPlay(action),
            ),
          );
        } else if (action is TongitsLayMeld &&
            _sameCards(action.cards, selectedCards)) {
          buttons.add(
            _ActionButton(label: 'LAY MELD', onPressed: () => onPlay(action)),
          );
        } else if (action is TongitsSapaw &&
            selectedCards.length == 1 &&
            selectedCards.single == action.card) {
          buttons.add(
            _ActionButton(
              label: 'SAPAW ON MELD ${action.meldIndex + 1}',
              onPressed: () => onPlay(action),
            ),
          );
        } else if (action is TongitsDiscard &&
            selectedCards.length == 1 &&
            selectedCards.single == action.card) {
          buttons.add(
            _ActionButton(
              label: 'DISCARD ${action.card.shortName}',
              onPressed: () => onPlay(action),
            ),
          );
        } else if (action is TongitsCallDraw) {
          buttons.add(
            _ActionButton(
              label: 'CALL A DRAW',
              color: TableTheme.woodLight,
              onPressed: () => onPlay(action),
            ),
          );
        }
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: const BoxDecoration(
        color: TableTheme.woodDark,
        border: Border(top: BorderSide(color: TableTheme.turnGold, width: 2)),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: buttons.isEmpty
            ? [
                const Text(
                  'Select card(s) to see valid actions',
                  style: TextStyle(color: TableTheme.chipInk),
                ),
              ]
            : buttons,
      ),
    );
  }

  bool _sameCards(List<Card> a, List<Card> b) =>
      a.length == b.length &&
      a.toSet().containsAll(b) &&
      b.toSet().containsAll(a);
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
