import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:galsuu_core/core.dart';

class PusoyController extends ChangeNotifier {
  PusoyController({
    required this.selectedSeat,
    required this.ante,
    this.seed,
    this.arrangementTimeout = const Duration(seconds: 60),
    this.pacing = const PacingConfig(),
  }) : assert(selectedSeat >= 0 && selectedSeat < 4),
       assert(arrangementTimeout > Duration.zero);

  final int selectedSeat;
  final int ante;
  final int? seed;
  final Duration arrangementTimeout;
  final PacingConfig pacing;

  late PusoyMatchEngine _engine;
  late PusoyMatchState _state;
  late List<String> _playerIds;
  final List<Card> _back = [];
  final List<Card> _middle = [];
  final List<Card> _front = [];
  bool _started = false;
  bool _submitting = false;
  bool _arranging = false;
  int _prefillShuffleCount = 0;
  Timer? _arrangementTimer;
  DateTime? _arrangementDeadline;

  PusoyMatchState get state => _state;
  bool get started => _started;
  bool get submitting => _submitting;
  bool get roundOver => _started && _state.roundComplete;
  bool get matchOver => _started && _state.matchComplete;
  bool get isArranging => _arranging;
  Duration? get arrangementTimeRemaining {
    final deadline = _arrangementDeadline;
    if (deadline == null) return null;
    final remaining = deadline.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  List<Card> get humanHand => _state.hands['you'] ?? const [];
  List<Card> get back => List.unmodifiable(_back);
  List<Card> get middle => List.unmodifiable(_middle);
  List<Card> get front => List.unmodifiable(_front);
  int get selectedCount => _back.length + _middle.length + _front.length;
  int get unplacedCount => humanHand.length - selectedCount;
  bool get arrangementComplete =>
      _back.length == 5 && _middle.length == 5 && _front.length == 3;
  bool get canSubmit => !_submitting && !roundOver && arrangementComplete;

  void start() {
    final bots = List.generate(3, (index) => 'bot${index + 1}');
    _playerIds = List.generate(
      4,
      (index) => index == selectedSeat
          ? 'you'
          : bots[index > selectedSeat ? index - 1 : index],
    );
    _engine = PusoyMatchEngine(
      playerIds: _playerIds,
      config: PusoyMatchConfig(ante: ante),
      seed: seed,
    );
    _state = _engine.newMatch(selectedSeat: selectedSeat);
    _started = true;
    _prefillShuffleCount = 0;
    _clearArrangement();
    _dealPreFilled();
    _startArrangementTimer();
    notifyListeners();
  }

  void startArranging() {
    if (roundOver || _arranging) return;
    _arranging = true;
    notifyListeners();
  }

  void autoArrange() {
    if (roundOver || _submitting) return;
    final arrangement = PusoyBot().chooseArrangement(humanHand);
    _back
      ..clear()
      ..addAll(arrangement.back);
    _middle
      ..clear()
      ..addAll(arrangement.middle);
    _front
      ..clear()
      ..addAll(arrangement.front);
    _arranging = true;
    notifyListeners();
  }

  void clearArrangement() {
    if (roundOver || _submitting || !_arranging) return;
    _dealPreFilled();
    notifyListeners();
  }

  Future<void> submit() async {
    if (!canSubmit) return;
    _cancelArrangementTimer();
    _submitting = true;
    notifyListeners();
    final arrangement = PusoyArrangement(
      back: List.of(_back),
      middle: List.of(_middle),
      front: List.of(_front),
    );
    try {
      _state = _engine.submitArrangement(_state, 'you', arrangement);
      for (final playerId in _playerIds) {
        if (playerId == 'you' || _state.roundComplete) continue;
        final bot = PusoyBot();
        final botArrangement = bot.chooseArrangement(_state.hands[playerId]!);
        _state = _engine.submitArrangement(_state, playerId, botArrangement);
      }
      _arranging = false;
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }

  void nextRound() {
    if (!roundOver || matchOver) return;
    _state = _engine.nextRound(_state);
    _clearArrangement();
    _dealPreFilled();
    _startArrangementTimer();
    notifyListeners();
  }

  bool get humanFoul =>
      canSubmit &&
      PusoyArrangement(back: _back, middle: _middle, front: _front).isFoul;

  String? naturalWinner() {
    final naturals = _state.naturals.entries
        .where((entry) => entry.value != null)
        .toList();
    if (naturals.isEmpty) return null;
    naturals.sort((a, b) {
      final points = b.value!.points.compareTo(a.value!.points);
      if (points != 0) return points;
      final aSuit = _highestSuit(a.key);
      final bSuit = _highestSuit(b.key);
      return bSuit.compareTo(aSuit);
    });
    return naturals.first.key;
  }

  int _highestSuit(String playerId) => _state.hands[playerId]!
      .map((card) => card.suit.tiebreakOrder)
      .reduce((a, b) => a > b ? a : b);

  void _clearArrangement() {
    _back.clear();
    _middle.clear();
    _front.clear();
    _arranging = false;
  }

  /// Deal the 13 cards straight into 3 / 5 / 5 rows in random order.
  /// The player only swaps positions from here — nothing is left unplaced.
  void _dealPreFilled() {
    if (roundOver || humanHand.isEmpty) return;
    final shuffleIndex = _prefillShuffleCount++;
    final rng = seed == null
        ? Random()
        : Random(seed! + _state.roundNumber * 1000 + shuffleIndex);
    final cards = List<Card>.of(humanHand)..shuffle(rng);
    _back
      ..clear()
      ..addAll(cards.take(5));
    _middle
      ..clear()
      ..addAll(cards.skip(5).take(5));
    _front
      ..clear()
      ..addAll(cards.skip(10).take(3));
  }

  /// Swap two cards wherever they sit in the three rows.
  void swapCards(Card first, Card second) {
    if (roundOver ||
        _submitting ||
        !_arranging ||
        first == second ||
        !humanHand.contains(first) ||
        !humanHand.contains(second)) {
      return;
    }
    final rows = [_back, _middle, _front];
    final firstRow = rows.indexWhere((row) => row.contains(first));
    final secondRow = rows.indexWhere((row) => row.contains(second));
    if (firstRow < 0 || secondRow < 0) return;
    final firstIndex = rows[firstRow].indexOf(first);
    final secondIndex = rows[secondRow].indexOf(second);
    rows[firstRow][firstIndex] = second;
    rows[secondRow][secondIndex] = first;
    notifyListeners();
  }

  void _startArrangementTimer() {
    _cancelArrangementTimer();
    if (roundOver) return;
    _arrangementDeadline = DateTime.now().add(arrangementTimeout);
    _scheduleArrangementTick();
  }

  void _scheduleArrangementTick() {
    final remaining = arrangementTimeRemaining;
    if (remaining == null) return;
    if (remaining <= Duration.zero) {
      _cancelArrangementTimer();
      autoArrange();
      unawaited(submit());
      return;
    }
    _arrangementTimer = Timer(
      remaining < const Duration(seconds: 1)
          ? remaining
          : const Duration(seconds: 1),
      _onArrangementTimer,
    );
  }

  void _onArrangementTimer() {
    final remaining = arrangementTimeRemaining;
    if (remaining == null) return;
    if (remaining <= Duration.zero) {
      _cancelArrangementTimer();
      autoArrange();
      unawaited(submit());
      return;
    }
    notifyListeners();
    _scheduleArrangementTick();
  }

  void _cancelArrangementTimer() {
    _arrangementTimer?.cancel();
    _arrangementTimer = null;
    _arrangementDeadline = null;
  }

  @override
  void dispose() {
    _cancelArrangementTimer();
    super.dispose();
  }
}

enum PusoyRow { back, middle, front }
