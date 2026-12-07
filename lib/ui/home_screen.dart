import 'package:flutter/material.dart';
import 'package:galsuu_core/core.dart';

import '../economy/economy_service.dart';
import 'galsuu_components.dart';
import 'galsuu_game_mode.dart';
import 'solo_setup_screen.dart';
import 'table_theme.dart';
import 'tables/table_audio.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.tableAudio});

  final TableAudio? tableAudio;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _economy = FirebaseEconomyService();
  EconomyWallet _wallet = const EconomyWallet(balance: 1000);
  PlayerAccountProfile? _account;
  int _offlineNet = 0;
  bool _loading = true;
  bool _signingIn = false;

  @override
  void initState() {
    super.initState();
    _loadWallet();
  }

  Future<void> _loadWallet() async {
    final wallet = await _economy.local.load();
    final account = await _economy.restoreSession();
    final offlineNet = await _economy.local.loadOfflineNet(DateTime.now());
    if (!mounted) return;
    setState(() {
      _account = account;
      _wallet = account?.wallet ?? wallet;
      _offlineNet = offlineNet;
      _loading = false;
    });
  }

  Future<void> _claimBonus() async {
    if (_account != null) {
      try {
        final claim = await _economy.claimDailyBonus();
        if (!mounted) return;
        final wallet = _wallet.copyWith(
          balance: claim.balance,
          lastBonusAt: DateTime.now(),
        );
        final account = _account!;
        setState(() {
          _wallet = wallet;
          _account = PlayerAccountProfile(
            uid: account.uid,
            displayName: account.displayName,
            avatarUrl: account.avatarUrl,
            wallet: wallet,
          );
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              claim.credited == 0
                  ? 'Today’s bonus is already claimed.'
                  : '${TableTheme.formatMoney(claim.credited)} added to your account wallet.',
            ),
          ),
        );
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not claim bonus: $error')),
        );
      }
      return;
    }

    final claimed = EconomyDailyBonus.claim(
      wallet: _wallet,
      config: _economy.config,
      now: DateTime.now(),
    );
    if (claimed.credited == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Today’s bonus is already claimed.')),
      );
      return;
    }
    await _economy.local.save(claimed.wallet);
    if (!mounted) return;
    setState(() => _wallet = claimed.wallet);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${TableTheme.formatMoney(claimed.credited)} added to your offline wallet.',
        ),
      ),
    );
  }

  Future<void> _signIn() async {
    setState(() => _signingIn = true);
    try {
      final account = await _economy.signInWithGoogle();
      if (!mounted) return;
      if (account == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Firebase sign-in is not configured.')),
        );
      } else {
        setState(() {
          _account = account;
          _wallet = account.wallet;
        });
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Sign-in failed: $error')));
    } finally {
      if (mounted) setState(() => _signingIn = false);
    }
  }

  void _openSetup(GalsuuGameMode mode) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SoloSetupScreen(
          mode: mode,
          wallet: _wallet,
          offlineNet: _offlineNet,
          tableAudio: widget.tableAudio,
        ),
      ),
    );
  }

  void _openUnavailable(String title) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => _UnavailableScreen(title: title)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TableTheme.feltDark,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'MAGANDANG GABI',
                                    style: TableTheme.label.copyWith(
                                      color: TableTheme.brass,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Ready to play?',
                                    style: TableTheme.display.copyWith(
                                      fontSize: 30,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_loading)
                              const SizedBox(
                                width: 88,
                                height: 40,
                                child: Center(
                                  child: SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ),
                              )
                            else
                              MoneyPill(balance: _wallet.balance),
                          ],
                        ),
                        const SizedBox(height: 18),
                        _DailyBonusCard(wallet: _wallet, onClaim: _claimBonus),
                        const SizedBox(height: 24),
                        Text(
                          'CHOOSE YOUR GAME',
                          style: TableTheme.label.copyWith(
                            color: TableTheme.brass,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _GameGrid(onSelect: _openSetup),
                        const SizedBox(height: 18),
                        _OfflineEarnings(net: _offlineNet),
                        const SizedBox(height: 20),
                        Text(
                          'Offline play is ready. Sign in to save your account across devices.',
                          textAlign: TextAlign.center,
                          style: TableTheme.secondary.copyWith(fontSize: 12),
                        ),
                        const SizedBox(height: 8),
                        GalsuuButton(
                          label: _signingIn
                              ? 'CONNECTING…'
                              : 'CONTINUE WITH GOOGLE',
                          icon: Icons.login,
                          kind: GalsuuButtonKind.secondary,
                          onPressed: _signingIn ? null : _signIn,
                          expand: true,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _BottomNavigation(
              onOpen: _openUnavailable,
              onSignIn: _signIn,
              signingIn: _signingIn,
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyBonusCard extends StatelessWidget {
  const _DailyBonusCard({required this.wallet, required this.onClaim});

  final EconomyWallet wallet;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final alreadyClaimed =
        wallet.lastBonusAt != null &&
        wallet.lastBonusAt!.year == now.year &&
        wallet.lastBonusAt!.month == now.month &&
        wallet.lastBonusAt!.day == now.day;
    final nextStreak = alreadyClaimed ? wallet.streakDay : wallet.streakDay + 1;
    final reward = EconomyConfig().dailyBonusForStreak(
      nextStreak < 1 ? 1 : nextStreak,
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TableTheme.wood,
        border: Border.all(color: TableTheme.cardBrass),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.card_giftcard,
            color: TableTheme.cardBrass,
            size: 26,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DAILY BONUS  ·  DAY ${nextStreak < 1 ? 1 : nextStreak}',
                  style: TableTheme.label.copyWith(
                    color: TableTheme.cardBrass,
                    fontSize: 9,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  alreadyClaimed
                      ? 'Come back tomorrow'
                      : 'Claim your ${TableTheme.formatMoney(reward)} reward',
                  style: TableTheme.body.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GalsuuButton(
            label: alreadyClaimed ? 'CLAIMED' : 'CLAIM',
            onPressed: alreadyClaimed ? null : onClaim,
          ),
        ],
      ),
    );
  }
}

class _GameGrid extends StatelessWidget {
  const _GameGrid({required this.onSelect});

  final ValueChanged<GalsuuGameMode> onSelect;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - 10) / 2;
      final modes = GalsuuGameMode.values;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final mode in modes)
            SizedBox(
              width: mode == GalsuuGameMode.pusoy
                  ? constraints.maxWidth
                  : width,
              child: _GameCard(mode: mode, onTap: () => onSelect(mode)),
            ),
        ],
      );
    },
  );
}

class _GameCard extends StatelessWidget {
  const _GameCard({required this.mode, required this.onTap});

  final GalsuuGameMode mode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = switch (mode) {
      GalsuuGameMode.fiveCards || GalsuuGameMode.tongits => TableTheme.brass,
      _ => TableTheme.oxblood,
    };
    return Material(
      color: TableTheme.felt,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            border: Border.all(color: TableTheme.feltMuted),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 3,
                height: 50,
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mode.label,
                      style: TableTheme.display.copyWith(fontSize: 17),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      mode.description.toUpperCase(),
                      style: TableTheme.label.copyWith(
                        color: TableTheme.secondaryText,
                        fontSize: 8,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Icon(mode.icon, size: 20, color: TableTheme.cream),
                  const SizedBox(height: 12),
                  ActionTag(label: 'SOLO', tone: GalsuuButtonKind.primary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfflineEarnings extends StatelessWidget {
  const _OfflineEarnings({required this.net});

  final int net;

  @override
  Widget build(BuildContext context) {
    final cap = EconomyConfig().offlineWinningsCap;
    final progress = (net.clamp(0, cap) / cap).toDouble();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TableTheme.wood,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('OFFLINE EARNINGS TODAY', style: TableTheme.label),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${TableTheme.formatMoney(net)} / ${TableTheme.formatMoney(cap)}',
                  style: TableTheme.money.copyWith(fontSize: 12),
                ),
              ),
              SizedBox(
                width: 88,
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: TableTheme.ink,
                  color: TableTheme.brass,
                  minHeight: 5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({
    required this.onOpen,
    required this.onSignIn,
    required this.signingIn,
  });

  final ValueChanged<String> onOpen;
  final VoidCallback onSignIn;
  final bool signingIn;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: TableTheme.ink,
      border: Border(top: BorderSide(color: TableTheme.wood, width: 1)),
    ),
    child: SafeArea(
      top: false,
      child: Row(
        children: [
          _NavItem(
            icon: Icons.grid_view,
            label: 'HOME',
            selected: true,
            onTap: () {},
          ),
          _NavItem(
            icon: Icons.leaderboard,
            label: 'LEADERBOARD',
            onTap: () => onOpen('Leaderboard'),
          ),
          _NavItem(
            icon: Icons.storefront,
            label: 'SHOP',
            onTap: () => onOpen('Shop'),
          ),
          _NavItem(
            icon: Icons.person_outline,
            label: signingIn ? '…' : 'PROFILE',
            onTap: onSignIn,
          ),
        ],
      ),
    ),
  );
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 62,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? TableTheme.brass : TableTheme.secondaryText,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TableTheme.label.copyWith(
                color: selected ? TableTheme.brass : TableTheme.secondaryText,
                fontSize: 8,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _UnavailableScreen extends StatelessWidget {
  const _UnavailableScreen({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TableTheme.feltDark,
    appBar: AppBar(title: Text(title)),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 36, color: TableTheme.brass),
            const SizedBox(height: 12),
            Text(
              '$title is not available yet.',
              style: TableTheme.display.copyWith(fontSize: 24),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'No sample rankings, shop items, or profile data are shown.',
              style: TableTheme.secondary,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}
