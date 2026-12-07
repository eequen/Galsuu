import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:galsuu_core/core.dart';

class TongitsController extends ChangeNotifier {
  TongitsController({
    required this.ante,
    this.seed,
    this.botDelay = const Duration(milliseconds: 900),
    this.challengeTimeout = const Duration(seconds: 10),
    this.pacing = const PacingConfig(),
  }) : assert(challengeTimeout > Duration.zero);

  static const humanId = 'you';

  final int ante;
  final int? seed;
  final Duration botDelay;
  final Duration challengeTimeout;
  final PacingConfig pacing;

  late TongitsGame _engine;
  late TongitsGameState _state;
  Timer? _challengeTimer;
  DateTime? _challengeDeadline;
  int _epoch = 0;
  int _round = 0;
  bool _started = false;

  TongitsGameState get state => _state;
  bool get started => _started;
  bool get humanTurn => _started && _state.actorId == humanId;
  bool get roundOver => _started && _state.isComplete;
  bool get humanChallenge =>
      humanTurn && _state.phase == TongitsTurnPhase.response;
  Duration? get challengeTimeRemaining {
    final deadline = _challengeDeadline;
    if (deadline == null) return null;
    final remaining = deadline.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  List<TongitsAction> get legalActions =>
      _started ? _engine.legalActions(_state) : const [];

  void start() {
    _epoch++;
    _round = 0;
    final ids = [humanId, 'bot1', 'bot2'];
    _engine = TongitsGame(
      playerIds: ids,
      config: TongitsConfig(ante: ante),
      seed: seed,
    );
    _started = true;
    _startRound();
  }

  void nextRound() {
    if (!roundOver) return;
    _startRound();
  }

  void playAction(TongitsAction action) {
    if (!humanTurn) return;
    _apply(action);
  }

  void _startRound() {
    _round++;
    _engine = TongitsGame(
      playerIds: const [humanId, 'bot1', 'bot2'],
      config: TongitsConfig(ante: ante),
      seed: seed == null ? null : seed! + _round,
    );
    _state = _engine.newGame(dealerIndex: (_round - 1) % 3);
    _syncChallengeTimer();
    notifyListeners();
    _pumpBots();
  }

  void _apply(TongitsAction action) {
    _state = _engine.apply(_state, action);
    _syncChallengeTimer();
    notifyListeners();
    _pumpBots();
  }

  void _syncChallengeTimer() {
    _cancelChallengeTimer();
    if (!humanChallenge) return;
    _challengeDeadline = DateTime.now().add(challengeTimeout);
    _scheduleChallengeTick();
  }

  void _scheduleChallengeTick() {
    final remaining = challengeTimeRemaining;
    if (remaining == null) return;
    if (remaining <= Duration.zero) {
      _cancelChallengeTimer();
      _apply(const TongitsDrawResponse(challenge: false));
      return;
    }
    _challengeTimer = Timer(
      remaining < const Duration(seconds: 1)
          ? remaining
          : const Duration(seconds: 1),
      _onChallengeTick,
    );
  }

  void _onChallengeTick() {
    final remaining = challengeTimeRemaining;
    if (remaining == null) return;
    if (remaining <= Duration.zero) {
      _cancelChallengeTimer();
      _apply(const TongitsDrawResponse(challenge: false));
      return;
    }
    notifyListeners();
    _scheduleChallengeTick();
  }

  void _cancelChallengeTimer() {
    _challengeTimer?.cancel();
    _challengeTimer = null;
    _challengeDeadline = null;
  }

  TongitsAction _chooseBotAction(String actor) {
    final legal = _engine.legalActions(_state);
    if (_state.phase == TongitsTurnPhase.response) {
      final deadwood = _state.deadwoodFor(actor);
      return TongitsDrawResponse(challenge: deadwood <= 12);
    }
    if (_state.phase == TongitsTurnPhase.draw) {
      final pickup = legal.whereType<TongitsTakeDiscardMeld>().toList();
      if (pickup.isNotEmpty) return pickup.first;
      final stock = legal.whereType<TongitsDrawStock>().toList();
      if (stock.isNotEmpty) return stock.first;
      final call = legal.whereType<TongitsCallDraw>().toList();
      if (call.isNotEmpty && _state.deadwoodFor(actor) <= 8) return call.first;
    }
    if (_state.phase == TongitsTurnPhase.meld) {
      final call = legal.whereType<TongitsCallDraw>().toList();
      if (call.isNotEmpty && _state.deadwoodFor(actor) <= 8) return call.first;
      final melds = legal.whereType<TongitsLayMeld>().toList()
        ..sort((a, b) => _cardValue(b.cards).compareTo(_cardValue(a.cards)));
      if (melds.isNotEmpty) return melds.first;
      final sapaw = legal.whereType<TongitsSapaw>().toList();
      if (sapaw.isNotEmpty) return sapaw.first;
    }
    final discards = legal.whereType<TongitsDiscard>().toList();
    if (discards.isNotEmpty) {
      final hand = _state.hands[actor]!;
      discards.sort(
        (a, b) =>
            _discardValue(hand, b.card).compareTo(_discardValue(hand, a.card)),
      );
      return discards.first;
    }
    return legal.first;
  }

  int _cardValue(List<Card> cards) =>
      cards.fold(0, (sum, card) => sum + TongitsRules.deadwoodCount([card]));

  int _discardValue(List<Card> hand, Card discard) {
    final remaining = hand.where((card) => card != discard).toList();
    final base = TongitsRules.deadwoodCount([discard]) * 10;
    final rankMates = remaining
        .where((card) => card.rank == discard.rank)
        .length;
    final sameSuitNeighbours = remaining.where((card) {
      if (card.suit != discard.suit) return false;
      final value = discard.rank == Rank.ace ? 1 : discard.rank.highValue;
      final other = card.rank == Rank.ace ? 1 : card.rank.highValue;
      return (value - other).abs() <= 2;
    }).length;
    return base - (rankMates + sameSuitNeighbours) * 3;
  }

  void _pumpBots() {
    final actor = _state.actorId;
    if (!_started || _state.isComplete || actor == null || actor == humanId) {
      return;
    }
    final epoch = _epoch;
    () async {
      if (botDelay > Duration.zero) await Future<void>.delayed(botDelay);
      if (epoch != _epoch || _state.actorId != actor || _state.isComplete) {
        return;
      }
      final action = _chooseBotAction(actor);
      _apply(action);
    }();
  }

  @override
  void dispose() {
    _epoch++;
    _cancelChallengeTimer();
    super.dispose();
  }
}
