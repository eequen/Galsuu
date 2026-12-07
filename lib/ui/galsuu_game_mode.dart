import 'package:flutter/material.dart';

enum GalsuuGameMode {
  fiveCards(
    label: '5 Cards',
    description: '2–10 players · Pair or better',
    icon: Icons.style,
    maxPlayers: 10,
  ),
  threeCards(
    label: '3 Cards',
    description: '2–17 players · Any hand',
    icon: Icons.filter_3,
    maxPlayers: 17,
  ),
  tongits(
    label: 'Tongits',
    description: '3 players · Sapaw & melds',
    icon: Icons.view_agenda,
    maxPlayers: 3,
  ),
  holdem(
    label: 'Hold’em',
    description: '2–9 players · Texas style',
    icon: Icons.sports_esports,
    maxPlayers: 9,
  ),
  pusoy(
    label: 'Pusoy',
    description: '4 players · 13-card arrange',
    icon: Icons.grid_view,
    maxPlayers: 4,
  );

  const GalsuuGameMode({
    required this.label,
    required this.description,
    required this.icon,
    required this.maxPlayers,
  });

  final String label;
  final String description;
  final IconData icon;
  final int maxPlayers;

  bool get hasFixedPlayerCount =>
      this == GalsuuGameMode.tongits || this == GalsuuGameMode.pusoy;

  int get defaultPlayerCount => switch (this) {
    GalsuuGameMode.fiveCards => 4,
    GalsuuGameMode.threeCards => 4,
    GalsuuGameMode.tongits => 3,
    GalsuuGameMode.holdem => 4,
    GalsuuGameMode.pusoy => 4,
  };
}
