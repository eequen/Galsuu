import 'package:flutter/material.dart';
import 'package:galsuu_core/core.dart';

import '../game/game_controller.dart';
import '../economy/economy_service.dart';
import 'table_screen.dart';
import 'table_theme.dart';

/// Game picker and solo setup: variant, players, ante, starting stack.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  GameVariant _variant = GameVariant.fiveCards;
  int _players = 4;
  int _ante = 2;
  int _stack = 500;
  int _botDelayMs = 450;
  final _economy = FirebaseEconomyService();
  int _balance = const EconomyConfig().startingBalance;
  String _accountLabel = 'Offline';
  bool _signingIn = false;

  @override
  void initState() {
    super.initState();
    _restoreAccount();
  }

  Future<void> _restoreAccount() async {
    final local = await _economy.local.load();
    if (!mounted) return;
    setState(() => _balance = local.balance);
    final account = await _economy.restoreSession();
    if (!mounted) return;
    if (account != null) {
      setState(() {
        _balance = account.wallet.balance;
        _accountLabel = account.displayName;
      });
    }
  }

  Future<void> _signIn() async {
    setState(() => _signingIn = true);
    try {
      final account = await _economy.signInWithGoogle();
      if (!mounted) return;
      if (account == null) {
        setState(() => _accountLabel = 'Firebase setup required');
      } else {
        setState(() {
          _balance = account.wallet.balance;
          _accountLabel = account.displayName;
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _accountLabel = 'Sign-in unavailable');
    } finally {
      if (mounted) setState(() => _signingIn = false);
    }
  }

  int get _maxPlayers => _variant == GameVariant.fiveCards ? 10 : 17;

  void _play() {
    final controller = GameController(
      variant: _variant,
      playerCount: _players,
      ante: _ante,
      initialStack: _stack,
      botDelay: Duration(milliseconds: _botDelayMs),
    );
    controller.start();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TableScreen(controller: controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Galsuu')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'GALSUU',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 6,
                      color: TableTheme.chipInk,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '5 Cards & 3 Cards · offline vs bots',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: TableTheme.chipInk),
                  ),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: TableTheme.feltDark,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: TableTheme.turnGold, width: 1),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'P$_balance',
                                style: const TextStyle(
                                  color: TableTheme.turnGold,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                _accountLabel,
                                style: const TextStyle(
                                  color: TableTheme.chipInk,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton(
                          onPressed: _signingIn ? null : _signIn,
                          child: Text(_signingIn ? 'Signing in…' : 'Google'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      for (final v in GameVariant.values)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: _ChoiceChipTile(
                              label: v.toString(),
                              selected: _variant == v,
                              onTap: () => setState(() {
                                _variant = v;
                                if (_players > _maxPlayers) {
                                  _players = _maxPlayers;
                                }
                              }),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _StepperRow(
                    label: 'Players',
                    value: '$_players',
                    min: 2,
                    max: _maxPlayers,
                    onChanged: (v) => setState(() => _players = v),
                  ),
                  _ChoiceRow(
                    label: 'Ante',
                    options: const [1, 2, 5, 10],
                    value: _ante,
                    selectedLabel: (v) => '$v',
                    onSelected: (v) => setState(() => _ante = v),
                  ),
                  _ChoiceRow(
                    label: 'Starting stack',
                    options: const [200, 500, 1000],
                    value: _stack,
                    selectedLabel: (v) => '$v',
                    onSelected: (v) => setState(() => _stack = v),
                  ),
                  _StepperRow(
                    label: 'Bot delay (ms)',
                    value: '$_botDelayMs',
                    min: 0,
                    max: 2000,
                    onChanged: (v) => setState(() => _botDelayMs = v),
                  ),
                  const SizedBox(height: 32),
                  FilledButton(
                    onPressed: _play,
                    style: FilledButton.styleFrom(
                      backgroundColor: TableTheme.felt,
                      minimumSize: const Size.fromHeight(56),
                      textStyle: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    child: const Text('PLAY'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChoiceChipTile extends StatelessWidget {
  const _ChoiceChipTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? TableTheme.felt : TableTheme.woodLight,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? TableTheme.turnGold : Colors.transparent,
              width: 2,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 18,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              color: TableTheme.chipInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 16, color: TableTheme.chipInk),
            ),
          ),
          _RoundButton(
            icon: Icons.remove,
            onTap: min < max && int.parse(value) > min
                ? () => onChanged(int.parse(value) - 1)
                : null,
          ),
          SizedBox(
            width: 56,
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: TableTheme.chipInk,
              ),
            ),
          ),
          _RoundButton(
            icon: Icons.add,
            onTap: int.parse(value) < max
                ? () => onChanged(int.parse(value) + 1)
                : null,
          ),
        ],
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.label,
    required this.options,
    required this.value,
    required this.selectedLabel,
    required this.onSelected,
  });

  final String label;
  final List<int> options;
  final int value;
  final String Function(int) selectedLabel;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 16, color: TableTheme.chipInk),
            ),
          ),
          for (final o in options)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _ChoiceChipTile(
                label: selectedLabel(o),
                selected: value == o,
                onTap: () => onSelected(o),
              ),
            ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: IconButton(
        onPressed: onTap,
        icon: Icon(icon),
        color: TableTheme.chipInk,
        disabledColor: const Color(0x66FFFFFF),
      ),
    );
  }
}
