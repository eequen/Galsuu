import 'package:audioplayers/audioplayers.dart';

abstract interface class TableAudio {
  Future<void> preload();
  Future<void> playShuffle();
  Future<void> playDeal();
  Future<void> dispose();
}

class FreesoundTableAudio implements TableAudio {
  Future<AudioPool>? _shufflePool;
  Future<AudioPool>? _dealPool;

  @override
  Future<void> preload() async {
    _shufflePool ??= AudioPool.createFromAsset(
      path: 'audio/card-shuffle.mp3',
      minPlayers: 1,
      maxPlayers: 1,
    );
    _dealPool ??= AudioPool.createFromAsset(
      path: 'audio/card-deal.mp3',
      minPlayers: 1,
      maxPlayers: 1,
    );
    await Future.wait([_shufflePool!, _dealPool!]);
  }

  @override
  Future<void> playShuffle() async {
    await preload();
    await (await _shufflePool!).start(volume: 0.75);
  }

  @override
  Future<void> playDeal() async {
    await preload();
    await (await _dealPool!).start(volume: 0.75);
  }

  @override
  Future<void> dispose() async {
    final pendingPools = <Future<AudioPool>?>[
      _shufflePool,
      _dealPool,
    ].whereType<Future<AudioPool>>();
    final pools = await Future.wait(pendingPools);
    await Future.wait(pools.map((pool) => pool.dispose()));
  }
}

class SilentTableAudio implements TableAudio {
  const SilentTableAudio();

  @override
  Future<void> preload() async {}

  @override
  Future<void> playShuffle() async {}

  @override
  Future<void> playDeal() async {}

  @override
  Future<void> dispose() async {}
}
