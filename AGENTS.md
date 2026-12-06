# AGENTS.md

Android card game app (APK) with five games, each playable offline vs bots or over local WiFi. Google account for saved money and leaderboards.

Games: **5 Cards, 3 Cards, Tongits, Texas Hold'em, Chinese Poker (Pusoy)**.

Items marked **[DEFAULT]** in `docs/` are assumptions the owner has not confirmed. Implement them as config values. The list is in `docs/open-questions.md`.

## Hard rules (always apply)

1. **Never generate images, sounds, or animations with AI.** Use only the sources in `docs/ui-assets.md`. Record every asset in `ATTRIBUTIONS.md` (name, author, URL, license, where used). Do not use an asset with an unclear license.
2. **No AI-looking design.** No generic gradients, stock neon, or template layouts. Aim for a real card-room feel: felt, real card faces, wood rails, physical-feeling motion.
3. **Game logic is pure.** `/core` has no UI, network, or Firebase imports.
4. **One shuffled 52-card deck per round.** Deal from the top, so duplicates are impossible. Use a secure RNG. Never rig the deck.
5. **Bots never see hidden information.** They get only the `PlayerView` a human at that seat would get.
6. **Money is server-authoritative.** Clients never write balances directly.
7. **Write unit tests first** for every rules module. Worked examples in the rules docs must pass as tests.
8. **Everything tunable is config**: ante rules, payouts, caps, timers, bonuses.

## Stack [DEFAULT]

Flutter + Flame, Firebase (Auth with Google Sign-In, Firestore, Cloud Functions), WebSocket host over local WiFi. Android 8.0+ (API 26). Output: signed APK and AAB. Godot 4 is an acceptable alternative if the owner chooses it.

## Architecture

```
/core         pure game logic (no Flutter imports)
  /cards      Card, Deck, Suit, Rank, shuffle
  /evaluators hand ranking and comparison per game
  /games      one rules engine (state machine) per game
  /players    Player interface and implementations
/net          host server, client, protocol, discovery
/economy      wallet, daily bonus, limits, leaderboard client
/ui           screens, table views, animation, audio
/assets       cards, textures, sounds, animations
```

### Player interface (the plug-in point)

```
abstract class Player {
  String id;
  Future<Action> decide(PlayerView view, List<Action> legalActions);
}
```

`PlayerView` holds only what that seat may see: own cards, public cards, pot, stacks, history, turn order.

Implementations: `HumanPlayer`, `BotPlayer`, `RemotePlayer`, and later `AgentPlayer` (the owner's own agent, out of scope for now). The engine only knows the interface.

The engine is a deterministic state machine: `state + action -> new state`. Validate every action against `legalActions`. Support replay from a seed plus action log.

## Shared rules

- Card rank high to low: A, K, Q, J, 10 ... 2. Ace is also low in A-2-3-4-5 straights **[DEFAULT]**.
- Suit order for tiebreaks, high to low: diamonds, hearts, spades, clubs (flower). Configurable per game **[DEFAULT: same everywhere]**.
- Currency: pesos, integers only.
- 5-card hand ranks, low to high: high card, pair, two pair, trio, straight, flush, full house, quads, straight flush. Full house is included (confirmed by the owner) and ranks between flush and quads, as in standard poker.
- Comparison order: hand rank, then main cards, then kickers high to low, then suit of the highest card (only if every value is identical).

## Which doc to read before working on X

| Task | Read |
|---|---|
| 5 Cards or 3 Cards | `docs/rules-5-3-cards.md` |
| Tongits | `docs/rules-tongits.md` |
| Texas Hold'em | `docs/rules-holdem.md` |
| Chinese Poker (Pusoy) | `docs/rules-pusoy.md` |
| Wallet, bonuses, leaderboard, accounts | `docs/economy.md` |
| WiFi multiplayer | `docs/multiplayer.md` |
| Bots | `docs/ai-bots.md` |
| Visuals, audio, animation, assets | `docs/ui-assets.md` |
| What to build and in what order | `docs/milestones.md` |
| Unconfirmed decisions | `docs/open-questions.md` |

If a doc conflicts with this file, this file wins. If something is unclear or marked **[DEFAULT]**, implement the default as config and note it in `docs/open-questions.md`.

## Git Rules

- Commit in small steps, never in one batch. One commit = one logical change (for example: "add Card and Suit", then "add Deck and shuffle", then "add 5-card evaluator", then its tests).
- Before every commit, run `dart analyze` and the tests. Commit only if there are no errors and all tests pass. If something fails, fix it first. Never commit broken code, and never use --no-verify.
- Push to GitHub after each commit (or after 2-3 small commits at most).
- Commit message format: `type: short description`, where type is feat, fix, test, refactor, docs, or chore. Example: `feat: add 5-card hand evaluator`.
- Write tests in the same step as the code they cover, or in the commit right after it. Do not postpone them.
- Never commit secrets or private files: keystores (.jks, .keystore), key.properties, google-services.json, service account keys, .env files, or API keys. Add them to .gitignore. If one is needed, tell the owner how to supply it locally.
- Never force-push or rewrite history on main. If a push is rejected, tell the owner.
- If a commit contains a mistake, fix it with a new commit. Do not amend pushed commits.
