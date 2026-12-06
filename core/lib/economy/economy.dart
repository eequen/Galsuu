class EconomyConfig {
  final int startingBalance;
  final int firstDailyBonus;
  final int dailyBonusStep;
  final int dailyBonusCap;
  final int bankruptRefill;
  final Duration bankruptRefillCooldown;
  final int tableEntryMultiplier;
  final int offlineWinningsCap;

  const EconomyConfig({
    this.startingBalance = 1000,
    this.firstDailyBonus = 100,
    this.dailyBonusStep = 50,
    this.dailyBonusCap = 500,
    this.bankruptRefill = 300,
    this.bankruptRefillCooldown = const Duration(hours: 6),
    this.tableEntryMultiplier = 20,
    this.offlineWinningsCap = 2000,
  });

  int dailyBonusForStreak(int streakDay) {
    if (streakDay < 1) {
      throw ArgumentError('streakDay must be at least 1');
    }
    return (firstDailyBonus + (streakDay - 1) * dailyBonusStep)
        .clamp(0, dailyBonusCap);
  }

  int tableEntryBalance(int ante) {
    if (ante <= 0) throw ArgumentError('ante must be positive');
    return ante * tableEntryMultiplier;
  }

  bool canEnterTable({required int balance, required int ante}) =>
      balance >= tableEntryBalance(ante);
}

class EconomyWallet {
  final int balance;
  final int streakDay;
  final DateTime? lastBonusAt;
  final DateTime? lastRefillAt;

  const EconomyWallet({
    required this.balance,
    this.streakDay = 0,
    this.lastBonusAt,
    this.lastRefillAt,
  });

  EconomyWallet copyWith({
    int? balance,
    int? streakDay,
    DateTime? lastBonusAt,
    DateTime? lastRefillAt,
  }) =>
      EconomyWallet(
        balance: balance ?? this.balance,
        streakDay: streakDay ?? this.streakDay,
        lastBonusAt: lastBonusAt ?? this.lastBonusAt,
        lastRefillAt: lastRefillAt ?? this.lastRefillAt,
      );
}

class EconomyLedger {
  final EconomyConfig config;

  const EconomyLedger({required this.config});

  int bet({required int balance, required int bet}) {
    if (bet < 0) throw ArgumentError('bet cannot be negative');
    if (bet > balance) throw ArgumentError('bet exceeds balance');
    return balance - bet;
  }

  ({int balance, int credited}) addOfflineNet({
    required int balance,
    required int net,
    required int alreadyWonToday,
  }) {
    if (net >= 0) {
      final remaining = (config.offlineWinningsCap - alreadyWonToday)
          .clamp(0, config.offlineWinningsCap);
      final credited = net > remaining ? remaining : net;
      return (balance: balance + credited, credited: credited);
    }
    final result = balance + net;
    final nextBalance = result < 0 ? 0 : result;
    final credited = nextBalance - balance;
    return (balance: nextBalance, credited: credited);
  }
}

class EconomyRefill {
  static ({EconomyWallet wallet, bool refilled}) apply({
    required EconomyWallet wallet,
    required int lowestAnte,
    required DateTime now,
  }) {
    if (wallet.balance >= lowestAnte) {
      return (wallet: wallet, refilled: false);
    }
    final lastRefill = wallet.lastRefillAt;
    if (lastRefill != null &&
        now.difference(lastRefill) <
            const EconomyConfig().bankruptRefillCooldown) {
      return (wallet: wallet, refilled: false);
    }
    const config = EconomyConfig();
    return (
      wallet: wallet.copyWith(
        balance: wallet.balance + config.bankruptRefill,
        lastRefillAt: now,
      ),
      refilled: true,
    );
  }
}

class EconomyDailyBonus {
  static ({EconomyWallet wallet, int credited}) claim({
    required EconomyWallet wallet,
    required EconomyConfig config,
    required DateTime now,
  }) {
    final last = wallet.lastBonusAt;
    if (last != null &&
        last.year == now.year &&
        last.month == now.month &&
        last.day == now.day) {
      return (wallet: wallet, credited: 0);
    }

    final consecutive = last != null &&
            now
                    .difference(DateTime.utc(last.year, last.month, last.day))
                    .inHours <
                48 &&
            now.day != last.day
        ? wallet.streakDay + 1
        : 1;
    final credited = config.dailyBonusForStreak(consecutive);
    return (
      wallet: wallet.copyWith(
        balance: wallet.balance + credited,
        streakDay: consecutive,
        lastBonusAt: now,
      ),
      credited: credited,
    );
  }
}

class PlayerAccountProfile {
  final String uid;
  final String displayName;
  final String? avatarUrl;
  final EconomyWallet wallet;

  const PlayerAccountProfile({
    required this.uid,
    required this.displayName,
    required this.wallet,
    this.avatarUrl,
  });
}

abstract class EconomyRepository {
  Future<PlayerAccountProfile?> restoreSession();
  Future<PlayerAccountProfile?> signInWithGoogle();
  Future<void> signOut();
  Stream<EconomyWallet> watchWallet(String uid);
  Future<PlayerAccountProfile> applyServerBalanceChange({
    required String operation,
    Map<String, Object?> parameters,
  });
}
