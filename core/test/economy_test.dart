import 'package:test/test.dart';

import 'package:galsuu_core/economy.dart';

void main() {
  const config = EconomyConfig();

  test('starting balance and entry requirement use economy config', () {
    expect(config.startingBalance, 1000);
    expect(config.tableEntryBalance(2), 40);
    expect(config.canEnterTable(balance: 39, ante: 2), isFalse);
    expect(config.canEnterTable(balance: 40, ante: 2), isTrue);
  });

  test('daily bonus uses streak and caps at P500', () {
    expect(config.dailyBonusForStreak(1), 100);
    expect(config.dailyBonusForStreak(3), 200);
    expect(config.dailyBonusForStreak(20), 500);
  });

  test('offline bot winnings cap applies only to positive net', () {
    final ledger = EconomyLedger(config: config);
    expect(
      ledger.addOfflineNet(
        balance: 1000,
        net: 1500,
        alreadyWonToday: 1000,
      ),
      (balance: 2000, credited: 1000),
    );
    expect(
      ledger.addOfflineNet(
        balance: 1000,
        net: -3000,
        alreadyWonToday: 2000,
      ),
      (balance: 0, credited: -1000),
    );
  });

  test('bankrupt refill follows balance and six-hour cooldown', () {
    final wallet = EconomyWallet(
      balance: 5,
      lastRefillAt: DateTime.utc(2026, 1, 1, 8),
    );
    final first = EconomyRefill.apply(
      wallet: wallet,
      lowestAnte: 10,
      now: DateTime.utc(2026, 1, 1, 14),
    );
    expect(first.wallet.balance, 305);
    expect(first.refilled, isTrue);

    final second = EconomyRefill.apply(
      wallet: first.wallet,
      lowestAnte: 10,
      now: DateTime.utc(2026, 1, 1, 19),
    );
    expect(second.wallet.balance, 305);
    expect(second.refilled, isFalse);
  });

  test('daily login bonus is claimed once per calendar day', () {
    final wallet = const EconomyWallet(balance: 1000);
    final first = EconomyDailyBonus.claim(
      wallet: wallet,
      config: config,
      now: DateTime.utc(2026, 1, 1, 9),
    );
    expect(first.credited, 100);
    expect(first.wallet.balance, 1100);
    final second = EconomyDailyBonus.claim(
      wallet: first.wallet,
      config: config,
      now: DateTime.utc(2026, 1, 1, 20),
    );
    expect(second.credited, 0);
  });

  test('wallet ledger rejects negative bet and emits integer changes', () {
    final ledger = EconomyLedger(config: config);
    expect(
      () => ledger.bet(balance: 100, bet: -1),
      throwsArgumentError,
    );
    expect(ledger.bet(balance: 100, bet: 40), 60);
  });
}
