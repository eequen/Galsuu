import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:galsuu_core/core.dart';

class HoldemController extends ChangeNotifier {
  HoldemController({
    required this.playerCount,
    required this.ante,
    required this.initialStack,
    this.seed,
    this.botDelay = const Duration(milliseconds: 900),
    this.pacing = const PacingConfig(),
  }) : assert(playerCount >= 2 && playerCount <= 9);

  static const humanId = 'you';

  final int playerCount;
  final int ante;
  final int initialStack;
  final int? seed;
  final Duration botDelay;
  final PacingConfig pacing;

  late TexasHoldemGame _engine;
  late TexasHoldemState _state;
  final Map<String, Random> _botRandom = {};
  int _epoch = 0;
  bool _started = false;

  TexasHoldemState get state => _state;
  bool get started => _started;
  bool get humanTurn => _started && _state.actorId == humanId;
  bool get handOver => _started && _state.isComplete;
  bool get gameOver =>
      handOver && _state.stacks.values.where((stack) => stack > 0).length < 2;
  List<TexasHoldemAction> get legalActions =>
      _started ? _engine.legalActions(_state) : const [];

  void start() {
    _epoch++;
    final ids = [
      humanId,
      for (var index = 1; index < playerCount; index++) 'bot$index',
    ];
    _engine = TexasHoldemGame(
      playerIds: ids,
      initialStacks: {for (final id in ids) id: initialStack},
      config: TexasHoldemConfig(smallBlind: ante, bigBlind: ante * 2),
      seed: seed,
    );
    final random = seed == null ? Random.secure() : Random(seed!);
    _botRandom
      ..clear()
      ..addEntries([
        for (var index = 1; index < playerCount; index++)
          MapEntry('bot$index', Random(random.nextInt(1 << 30))),
      ]);
    _state = _engine.newHand();
    _started = true;
    notifyListeners();
    _pumpBots();
  }

  void nextHand() {
    if (!handOver || gameOver) return;
    _state = _engine.newHand(_state);
    notifyListeners();
    _pumpBots();
  }

  void playAction(TexasHoldemAction action) {
    if (!humanTurn) return;
    _state = _engine.apply(_state, action);
    notifyListeners();
    _pumpBots();
  }

  HandResult5? handFor(String playerId) {
    if (!_state.isComplete || !_state.holeCards.containsKey(playerId)) {
      return null;
    }
    return HoldemEvaluator.evaluate([
      ..._state.holeCards[playerId]!,
      ..._state.communityCards,
    ]);
  }

  double _botStrength(String playerId) {
    final cards = [..._state.holeCards[playerId]!, ..._state.communityCards];
    if (cards.length < 5) {
      final ranks = cards.map((card) => card.rank.highValue).toList()..sort();
      final high = ranks.isEmpty ? 0 : ranks.last;
      final pair =
          ranks.length >= 2 &&
          ranks[ranks.length - 1] == ranks[ranks.length - 2];
      return pair ? 0.62 : (high / 14) * 0.5;
    }
    HandResult5? best;
    for (var a = 0; a < cards.length - 4; a++) {
      for (var b = a + 1; b < cards.length - 3; b++) {
        for (var c = b + 1; c < cards.length - 2; c++) {
          for (var d = c + 1; d < cards.length - 1; d++) {
            for (var e = d + 1; e < cards.length; e++) {
              final result = const Evaluator5().evaluate([
                cards[a],
                cards[b],
                cards[c],
                cards[d],
                cards[e],
              ]);
              if (best == null || compareHand5(result, best) > 0) best = result;
            }
          }
        }
      }
    }
    return best!.rank.value / HandRank5.straightFlush.value;
  }

  void _pumpBots() {
    final actor = _state.actorId;
    if (!_started || _state.isComplete || actor == null || actor == humanId) {
      return;
    }
    final epoch = _epoch;
    () async {
      if (botDelay > Duration.zero) await Future<void>.delayed(botDelay);
      if (epoch != _epoch || _state.isComplete || _state.actorId != actor) {
        return;
      }
      final legal = _engine.legalActions(_state);
      final strength = _botStrength(actor);
      final random = _botRandom[actor]!;
      TexasHoldemAction action;
      if (legal.any((candidate) => candidate is TexasHoldemCheck)) {
        final raises = legal.whereType<TexasHoldemRaise>().toList();
        action = strength > 0.82 && raises.isNotEmpty && random.nextInt(4) == 0
            ? raises.first
            : const TexasHoldemCheck();
      } else {
        final calls = legal.whereType<TexasHoldemCall>().toList();
        action = strength < 0.22 || calls.isEmpty
            ? const TexasHoldemFold()
            : const TexasHoldemCall();
      }
      _state = _engine.apply(_state, action);
      notifyListeners();
      _pumpBots();
    }();
  }

  @override
  void dispose() {
    _epoch++;
    super.dispose();
  }
}
