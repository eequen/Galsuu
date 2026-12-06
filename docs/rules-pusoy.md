# Chinese Poker (Pusoy)

## Setup
- 4 players, 13 cards each from one deck.
- **Solo mode:** the player picks a seat (1 to 4) before the match. The seat decides whether they are the first banker.
- **Match:** **12 rounds**. The banker role rotates by seat each round, so every player is banker **3 times** (12 / 4).
- The banker has **no special advantage**. Standard rules apply to everyone.

## Arrangement
- Split 13 cards into **back (5), middle (5), front (3)**.
- Back must be at least as strong as middle, and middle at least as strong as front. Breaking this is a **foul**.
- Arrangement timer is configurable, with 60 seconds as a starting value. On timeout, auto-arrange with the best legal split.

## Scoring [DEFAULT]
- Each row is compared against **each opponent**. Win a row = +1, lose = -1, identical strength = push (standard).
- **Scoop:** winning all 3 rows against one opponent pays a +3 bonus (6 total against that opponent).
- **Foul:** the fouled player loses all three rows to every non-fouled opponent (a scoop). Two fouls against each other cancel.
- Points times the ante give pesos.
- Royalties (bonus points for strong rows) are **optional and off by default**. Build the hook so they can be added.
- Front row is 3 cards, so only high card, pair, and trio are possible.

## Naturals (special hands)
If a player's 13 cards form a natural, they win automatically without arranging. Check naturals **before** any arrangement, including for bots.

**[DEFAULT] payout table (points per opponent), keep in config:**

| Natural | Points |
|---|---|
| Clean Dragon (A to K, one suit) | 36 |
| Dragon (A to K, mixed suits) | 13 |
| Twelve royalties (12 or more of J, Q, K, A) | 10 |
| Three straight flushes | 8 |
| Four trips | 6 |
| All one color | 6 |
| Six pairs | 4 |
| Three flushes | 4 |
| Three straights | 4 |
| All big (8+) or all small (7-) | 3 |

- A natural beats any normal arrangement, even a perfect scoop.
- If two players have naturals, the higher natural wins. Suit order breaks an exact tie.
- Rarer naturals pay more. Naturals appear at natural odds. **Do not rig the deck.**
- A natural triggers a special animation and sound.

## Match end
- After round 12, the highest total wins the match.
- Wallet and leaderboard update **once, at match end**. Quitting early is a forfeit, with current losses applied.

## Tests
Row evaluation for 5-card and 3-card rows, foul detection, scoop scoring, every natural detector (including overlaps, where the highest applies), banker rotation across 12 rounds, seat choice.
