import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:galsuu_core/core.dart';

/// Drives one 5 Cards / 3 Cards game for the table UI.
///
/// Wraps [FiveThreeEngine]: the human seat (`you`) acts through
/// [playAction], bots act on their own after [botDelay], and the widget tree
/// listens through [notifyListeners]. All rules stay in `galsuu_core` — this
/// class only sequences turns.
class GameController extends ChangeNotifier {
  GameController({
    required this.variant,
    this.playerCount = 4,
    this.ante = 2,
    this.initialStack = 500,
    this.seed,
    this.botDelay = const Duration(milliseconds: 900),
    this.turnTimeout = const Duration(seconds: 15),
    this.pacing = const PacingConfig(),
  }) : assert(playerCount >= 2);

  /// The seat the human plays.
  static const String humanId = 'you';

  final GameVariant variant;
  final int playerCount;
  final int ante;
  final int initialStack;

  /// Seed for a reproducible shuffle; null means a secure shuffle.
  final int? seed;

  /// Pause before each bot decision (0 in tests).
  final Duration botDelay;

  /// Turn timeout for human players. When exceeded, auto-fold.
  final Duration turnTimeout;

  /// Shared table pacing (deal, reveal, street delays).
  final PacingConfig pacing;

  late FiveThreeEngine _engine;
  late GameState _state;
  final Map<String, Player> _bots = {};
  bool _started = false;
  bool _botPending = false;
  int _epoch = 0;
  int _potAfterStart = 0;

  Timer? _turnTimer;
  DateTime? _turnTimerDeadline;

  GameState get state => _state;
  bool get started => _started;

  /// Remaining time on the turn timer in milliseconds. Null if not running.
  int? get turnTimeRemaining {
    if (_turnTimerDeadline == null) return null;
    final remaining = _turnTimerDeadline!.difference(DateTime.now()).inMilliseconds;
    return remaining > 0 ? remaining : 0;
  }

  /// True once only one player (or none) still holds money, or nobody can
  /// afford the ante any more.
  bool get gameOver {
    if (!_started) return false;
    final holders = _state.stacks.values.where((s) => s > 0).length;
    if (holders <= 1) return true;
    return !_state.bettingOpen && !_engine.canStartRound(_state);
  }

  bool get roundOver =>
      _started && _state.roundNumber > 0 && !_state.bettingOpen;

  bool get humanTurn =>
      _started && _state.bettingOpen && _state.actorId == humanId;

  void _startTurnTimer() {
    _cancelTurnTimer();
    if (!humanTurn) return;
    _turnTimerDeadline = DateTime.now().add(turnTimeout);
    _turnTimer = Timer(turnTimeout, _onTurnTimeout);
  }

  void _cancelTurnTimer() {
    _turnTimer?.cancel();
    _turnTimer = null;
    _turnTimerDeadline = null;
  }

  void _onTurnTimeout() {
    if (!humanTurn) return;
    // Auto-fold on timeout
    _state = _engine.apply(_state, const FoldAction());
    _turnTimerDeadline = null;
    _turnTimer = null;
    notifyListeners();
    _pump();
  }

  /// Seats that have shown their cards this round (showdown bettors, or the
  /// whole-pot winner when nobody bet). Hidden while betting is open.
  Set<String> get revealedSeats {
    if (!_started || _state.bettingOpen) return const {};
    if (_state.bets.isEmpty) {
      final w = _state.lastWinner;
      return w == null ? const {} : {w};
    }
    return _state.bettors.toSet();
  }

  List<Action> get legalActions =>
      _started ? _engine.legalActions(_state) : const [];

  PlayerView get humanView => _engine.viewFor(_state, humanId);

  /// Seats in stable creation order for panel layout.
  List<String> get displayOrder => _state.seatOrder;

  String? get actorId => _state.actorId;

  /// Pot right after the ante/deal, to reconstruct a round's payout.
  int get potAfterStart => _potAfterStart;

  /// Starts a fresh game and deals round 1.
  void start() {
    _epoch++;
    _botPending = false;
    _engine = FiveThreeEngine(
      variant: variant,
      config: GameConfig(
        ante: ante,
        turnTimeout: turnTimeout.inMilliseconds,
        botDelay: botDelay.inMilliseconds,
      ),
      seed: seed,
    );
    final ids = [humanId, for (var i = 1; i < playerCount; i++) 'bot$i'];
    _state = _engine.newGame(playerIds: ids, initialStack: initialStack);
    final rng = seed != null ? Random(seed!) : Random();
    _bots.clear();
    for (var i = 1; i < playerCount; i++) {
      _bots['bot$i'] =
          BotPlayer('bot$i', random: Random(rng.nextInt(1 << 30)));
    }
    _started = true;
    _dealRound();
  }

  /// Deals the next round (button on the table).
  void nextRound() {
    if (!_started || _state.bettingOpen || gameOver) return;
    _dealRound();
  }

  /// Applies the human's action when it is his turn.
  void playAction(Action action) {
    if (!humanTurn) return;
    _cancelTurnTimer();
    _state = engineApply(action);
    notifyListeners();
    _pump();
  }

  /// Engine transition, kept separate so tests can observe illegal throws.
  @visibleForTesting
  GameState engineApply(Action action) => _engine.apply(_state, action);

  /// Hand-rank name of a seat's current cards ("pair", "flush", ...), for
  /// display only — a player may always read his own cards.
  String? handRankName(String playerId) {
    final cards = _state.hands[playerId];
    if (cards == null || cards.isEmpty) return null;
    return _state.variant == GameVariant.fiveCards
        ? const Evaluator5().evaluate(cards).rank.name
        : const Evaluator3().evaluate(cards).rank.name;
  }

  /// Reconstruction of the finished round, for the result banner.
  ({String? winner, int received, int potLeft, bool wholePot})?
      get roundResult {
    if (!roundOver) return null;
    final betsSum = _state.bets.values.fold<int>(0, (a, b) => a + b);
    final potAtResolve = _potAfterStart + betsSum;
    return (
      winner: _state.lastWinner,
      received: potAtResolve - _state.pot,
      potLeft: _state.pot,
      wholePot: _state.bets.isEmpty && _state.lastWinner != null,
    );
  }

  /// Most recent actions, newest last, for the table ticker.
  List<({String playerId, Action action})> recentActions({int count = 5}) {
    final log = _state.actionLog;
    if (log.length <= count) return log;
    return log.sublist(log.length - count);
  }

  void _dealRound() {
    _cancelTurnTimer();
    final next = _engine.startRound(_state);
    if (identical(next, _state)) {
      // Nobody can afford the ante: game over, nothing to deal.
      notifyListeners();
      return;
    }
    _state = next;
    _potAfterStart = _state.pot;
    notifyListeners();
    _pump();
  }

  /// Lets the bots play until the human is up or the round ends.
  void _pump() {
    if (_botPending) return;
    final actor = _state.actorId;
    if (!_state.bettingOpen || actor == null) {
      notifyListeners();
      return;
    }
    if (actor == humanId) {
      _startTurnTimer();
      notifyListeners();
      return;
    }
    _botPending = true;
    final epoch = _epoch;
    final bot = _bots[actor]!;
    () async {
      if (botDelay > Duration.zero) {
        await Future<void>.delayed(botDelay);
      }
      if (epoch != _epoch) {
        _botPending = false;
        return;
      }
      final legal = _engine.legalActions(_state);
      final action = await bot.decide(_engine.viewFor(_state, actor), legal);
      _botPending = false;
      if (epoch != _epoch) return;
      _state = _engine.apply(_state, action);
      notifyListeners();
      _pump();
    }();
  }

  @override
  void dispose() {
    _epoch++; // cancels any pending bot future
    _cancelTurnTimer();
    super.dispose();
  }
}
