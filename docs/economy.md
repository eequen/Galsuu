# Accounts and Economy

## Accounts
- Google Sign-In through Firebase Auth. Cache the session so offline play works without internet.
- Per user: `uid`, display name, avatar, wallet balance, stats, cosmetics, daily-streak data, timestamps.

## Wallet
- Stored in Firestore. **Cloud Functions** apply every balance change. Clients never write the balance (enforce with security rules).
- Offline play uses a local ledger that syncs on reconnect. Sync validates against the daily cap before it is accepted.

## Fair earning system [DEFAULT]

| Rule | Value |
|---|---|
| Starting money | P1,000 |
| Daily login bonus | P100 on day 1, +P50 per streak day, capped at P500 |
| Bankrupt refill | If the balance is below the lowest ante, give P300, with a 6-hour cooldown |
| Table entry | Balance must be at least 20x the ante |
| Bet limit | Never more than the player's balance |
| Offline winnings cap | P2,000 net per day from bot games. Losses are not capped |
| Bot tier rewards | Hard bots can pay a higher multiplier than Easy |
| Leaderboard | Weekly net winnings, **multiplayer only**, reset every Monday |
| Money sinks | Card backs, table felt, avatars, emotes, bought with pesos |

- Everything above lives in one `economy_config` (or Firebase Remote Config).
- **Anti-cheat for WiFi games:** the host runs the game, but a result is only accepted when **all clients confirm** the outcome. Cap the maximum swing per match, and flag abnormal win rates.
- Leaderboard entries are written by Cloud Functions only.
- Pusoy and other match games: apply wallet changes once at match end.
