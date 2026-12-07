# Tongits

3 players. **[DEFAULT]** Standard Filipino rules. Confirm house variations with the owner.

- **Deal:** the dealer gets 13 cards, the other two get 12. The rest is the stock. The dealer discards first.
- **Turn:** draw one card from the stock, or take the top discard **only if it immediately forms a meld** with cards in hand. Then optionally meld, then discard.
- **Melds:** a set (3 or 4 cards of one rank) or a run (3 or more consecutive cards of one suit). Ace is low in runs **[DEFAULT]**.
- **Sapaw:** a player may add cards to any exposed meld, including opponents' melds.
- **Tongits:** a player who empties his hand wins immediately.
- **Draw (call):** a player with at least one meld may call a draw on his turn. Opponents either **fold** (the caller wins) or **challenge**. On a challenge, the lowest deadwood total wins. A tie goes to the challenger **[DEFAULT]**.
- **Challenge timer:** the response sheet lasts 10 seconds. If the player does not respond, automatically fold and accept the call **[OWNER CONFIRMED, 2026-12-06]**.
- **Stock runs out:** the lowest deadwood total wins.
- **Card values:** A = 1, 2 to 10 = face value, J, Q, K = 10.
- **Payout [DEFAULT]:** each loser pays the winner the ante. Bonuses (multiples of the ante) for Tongits, a hidden-hand win, and a burned player (never made a meld). Keep all bonuses in a config table.

## Tests
Meld validation (sets, runs, ace low), sapaw legality, discard-pickup legality, deadwood count, call/fold/challenge outcomes, stock exhaustion.
