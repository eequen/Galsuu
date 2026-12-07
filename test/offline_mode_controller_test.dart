import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:galsuu_core/core.dart';

import 'package:cardgame/game/holdem_controller.dart';
import 'package:cardgame/game/pusoy_controller.dart';
import 'package:cardgame/game/tongits_controller.dart';

void main() {
  test('Holdem controller accepts a legal human action', () {
    final controller = HoldemController(
      playerCount: 2,
      ante: 2,
      initialStack: 100,
      seed: 12,
      botDelay: Duration.zero,
    )..start();
    addTearDown(controller.dispose);

    expect(controller.humanTurn, isTrue);
    expect(controller.state.holeCards['you'], hasLength(2));
    controller.playAction(
      controller.legalActions.whereType<TexasHoldemFold>().first,
    );
    expect(controller.handOver, isTrue);
  });

  test('Tongits controller advances from opening discard to bot play', () {
    final controller = TongitsController(
      ante: 2,
      seed: 40,
      botDelay: Duration.zero,
    )..start();
    addTearDown(controller.dispose);

    expect(controller.humanTurn, isTrue);
    expect(controller.state.hands['you'], hasLength(13));
    final discard = controller.legalActions.whereType<TongitsDiscard>().first;
    controller.playAction(discard);

    expect(controller.state.phase, isNot(TongitsTurnPhase.initialDiscard));
  });

  test('Tongits challenge response times out as a fold', () async {
    TongitsController? respondingController;
    for (var seed = 0; seed < 30 && respondingController == null; seed++) {
      final candidate = TongitsController(
        ante: 2,
        seed: seed,
        botDelay: Duration.zero,
        challengeTimeout: const Duration(milliseconds: 60),
      )..start();
      for (
        var turn = 0;
        turn < 500 && !candidate.humanChallenge && !candidate.roundOver;
        turn++
      ) {
        if (candidate.humanTurn) {
          final legal = candidate.legalActions;
          TongitsAction? action;
          switch (candidate.state.phase) {
            case TongitsTurnPhase.initialDiscard:
            case TongitsTurnPhase.discard:
              final discards = legal.whereType<TongitsDiscard>();
              if (discards.isNotEmpty) action = discards.first;
            case TongitsTurnPhase.draw:
              final pickup = legal.whereType<TongitsTakeDiscardMeld>();
              final stock = legal.whereType<TongitsDrawStock>();
              if (pickup.isNotEmpty) {
                action = pickup.first;
              } else if (stock.isNotEmpty) {
                action = stock.first;
              }
            case TongitsTurnPhase.meld:
              final melds = legal.whereType<TongitsLayMeld>();
              final sapaw = legal.whereType<TongitsSapaw>();
              final discards = legal.whereType<TongitsDiscard>();
              if (melds.isNotEmpty) {
                action = melds.first;
              } else if (sapaw.isNotEmpty) {
                action = sapaw.first;
              } else if (discards.isNotEmpty) {
                action = discards.first;
              }
            case TongitsTurnPhase.response:
            case TongitsTurnPhase.finished:
              break;
          }
          if (action != null) candidate.playAction(action);
        }
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      if (candidate.humanChallenge) {
        respondingController = candidate;
      } else {
        candidate.dispose();
      }
    }

    expect(respondingController, isNotNull);
    final controller = respondingController!;
    addTearDown(controller.dispose);
    final responseEnded = Completer<void>();
    controller.addListener(() {
      if (!controller.humanChallenge && !responseEnded.isCompleted) {
        responseEnded.complete();
      }
    });

    await responseEnded.future.timeout(const Duration(seconds: 2));

    expect(controller.state.challengers, isNot(contains('you')));
  });

  test(
    'Pusoy controller accepts and resolves a complete arrangement',
    () async {
      final controller = PusoyController(selectedSeat: 1, ante: 2, seed: 42)
        ..start();
      addTearDown(controller.dispose);

      expect(controller.humanHand, hasLength(13));
      expect(controller.state.playerIds[1], 'you');
      if (controller.roundOver) return;
      expect(controller.back, hasLength(5));
      expect(controller.middle, hasLength(5));
      expect(controller.front, hasLength(3));
      expect(controller.unplacedCount, 0);
      controller.startArranging();

      final backCard = controller.back.first;
      final frontCard = controller.front.first;
      controller.swapCards(backCard, frontCard);
      expect(controller.back, contains(frontCard));
      expect(controller.front, contains(backCard));
      expect({
        ...controller.back,
        ...controller.middle,
        ...controller.front,
      }, hasLength(13));

      expect(controller.canSubmit, isTrue);
      await controller.submit();
      expect(controller.roundOver, isTrue);
      expect(
        controller.state.roundPoints.values.fold<int>(0, (a, b) => a + b),
        0,
      );
    },
  );

  test('Pusoy auto-arrange chooses a legal split for review', () {
    final controller = PusoyController(
      selectedSeat: 0,
      ante: 2,
      seed: 1,
      arrangementTimeout: const Duration(minutes: 1),
    )..start();
    addTearDown(controller.dispose);
    if (controller.roundOver) return;

    expect(controller.isArranging, isFalse);
    controller.startArranging();
    controller.autoArrange();

    expect(controller.canSubmit, isTrue);
    expect(controller.humanFoul, isFalse);
    expect(controller.unplacedCount, 0);
  });

  test('Pusoy clear deals a new pre-filled arrangement', () {
    final controller = PusoyController(
      selectedSeat: 0,
      ante: 2,
      seed: 1,
      arrangementTimeout: const Duration(minutes: 1),
    )..start();
    addTearDown(controller.dispose);
    if (controller.roundOver) return;

    final before = [
      ...controller.front,
      ...controller.middle,
      ...controller.back,
    ];
    controller.startArranging();
    controller.clearArrangement();
    final after = [
      ...controller.front,
      ...controller.middle,
      ...controller.back,
    ];

    expect(after, isNot(before));
    expect(controller.front, hasLength(3));
    expect(controller.middle, hasLength(5));
    expect(controller.back, hasLength(5));
    expect({
      ...controller.front,
      ...controller.middle,
      ...controller.back,
    }, hasLength(13));
  });

  test('Pusoy arrangement timeout auto-arranges and submits', () async {
    PusoyController? activeController;
    for (var seed = 0; seed < 100; seed++) {
      final candidate = PusoyController(
        selectedSeat: 0,
        ante: 2,
        seed: seed,
        arrangementTimeout: const Duration(milliseconds: 20),
      )..start();
      if (!candidate.roundOver) {
        activeController = candidate;
        break;
      }
      candidate.dispose();
    }

    expect(activeController, isNotNull);
    final controller = activeController!;
    addTearDown(controller.dispose);
    final roundFinished = Completer<void>();
    controller.addListener(() {
      if (controller.roundOver && !roundFinished.isCompleted) {
        roundFinished.complete();
      }
    });

    await roundFinished.future.timeout(const Duration(seconds: 10));

    expect(controller.roundOver, isTrue);
    expect(controller.state.arrangements['you']!.isFoul, isFalse);
  });
}
