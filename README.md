# Galsuu

Android card game app (Flutter + Flame) with five games: **5 Cards, 3 Cards,
Tongits, Texas Hold'em, and Chinese Poker (Pusoy)**. Each game is playable
offline against bots or over local WiFi.

## Project layout

```
/core         pure game logic (Dart package, no Flutter imports)
  /cards      Card, Deck, Suit, Rank, shuffle
  /evaluators hand ranking and comparison per game
  /games      one rules engine (state machine) per game
  /players    Player interface and implementations
/net          host server, client, protocol, discovery (planned)
/economy      wallet, daily bonus, limits, leaderboard client (planned)
/ui           screens, table views, animation, audio (planned)
/assets       cards, textures, sounds, animations (planned)
docs/         rules, milestones, open questions (see AGENTS.md)
```

See `AGENTS.md` for the hard rules and `docs/milestones.md` for the build order.

## Commands

```sh
# Pure game logic: analyze + unit tests
cd core && dart analyze && dart test

# Flutter app
flutter analyze && flutter test
flutter run

# Text debug table for 5 Cards / 3 Cards (from core/)
dart run bin/play.dart                    # interactive, you vs bots
dart run bin/play.dart --variant 3 --auto --seed 42
```

## Status

Milestone 1 is done: core card model, deck, and hand evaluators with unit tests.
Milestone 2 is done: the 5 Cards / 3 Cards engine (deterministic state machine,
ante/sit-out, betting, showdown, turn order, seed + action-log replay) with unit
tests covering the four worked examples, plus a text debug table
(`core/bin/play.dart`). See `docs/milestones.md`.

Milestone 3 is done: Texas Hold'em, Pusoy, and Tongits core engines with tests.
Milestone 4 is done: difficulty/personality bots and a bot-vs-bot harness.
Milestone 5 UI/asset pass: the 5/3 table uses the CC0 52-card deck and 2-card
back assets, with coded deal motion and haptic feedback. Licensed sources are
recorded in `ATTRIBUTIONS.md`.
Milestone 6 economy foundation is done: local wallet cache, Google/Firebase
account adapter, Firestore security rules, and server-authoritative callable
wallet functions are included. Firebase project credentials remain local.
