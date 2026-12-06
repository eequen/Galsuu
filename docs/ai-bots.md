# AI Bots (Solo Mode)

All bots implement `Player`. Three difficulty levels (Easy, Normal, Hard) share the same logic. Easy makes deliberate mistakes, Hard does not. Each bot has a personality (tight, loose, aggressive, bluffer) so the table feels human.

**Bots never read hidden information.** They only use `PlayerView`.

- **5 Cards / 3 Cards:** estimate the chance of beating the other bettors from hand rank, players remaining, and pot size. Choose fold, small bet, or all-in. Consider seat position, since late seats have more information (the last bettor can win the pot if nobody bets).
- **Hold'em:** Monte Carlo equity (a few thousand simulations in about 300 ms), compared with pot odds. Add position, bluffs, semi-bluffs, and opponent tracking (how often each one bets or raises).
- **Pusoy:** check for naturals first. Otherwise enumerate legal splits, score each by expected row wins, and avoid fouls. Hard bots also consider royalties if enabled.
- **Tongits:** track discards and exposed melds, estimate what opponents need, avoid dangerous discards, and decide when to draw, call, or challenge based on deadwood.

## Testing
- Run thousands of bot-vs-bot games in CI.
- Hard must beat Easy by a clear margin.
- No bot may make an illegal move or access hidden information (enforce by only passing `PlayerView`).
- Bot decision time budget: about 300 ms on a mid-range phone. Add a short human-like delay in the UI, not in the bot.
