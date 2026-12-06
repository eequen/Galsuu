# 5 Cards and 3 Cards

The owner's original game. Same mechanics in both versions, except as noted.

## Setup
- 5 Cards: 2 to 10 players, 5 cards each. 3 Cards: 2 to 17 players, 3 cards each (52 / 3).
- Solo mode: the player chooses the number of players and the ante.
- One shuffled deck per round, no duplicates.

## Pot and ante
- Every player puts the ante into the pot at the start of a round **when the pot is too small**.
- **[DEFAULT]** Ante is collected when `pot < ante * playerCount * 2`. Otherwise the pot carries over. Keep the multiplier configurable.
- A player who cannot afford the ante sits out that round.

## Betting
- Players act in seat order. Each player folds or bets.
- A bet is a multiple of the ante (1x, 2x, 3x ...) and **cannot exceed the current pot**. A bet equal to the pot is an **all-in**.
- A bet goes into the pot immediately, so later players see a bigger pot and can bet up to the new total.
- A player can never bet more than they own.
- **5 Cards:** a bet needs **a pair or better**. A high-card hand auto-folds.
- **3 Cards:** any hand can bet, including high card.

## Hand ranks
- 5 Cards: see AGENTS.md.
- 3 Cards **[DEFAULT]**: high card, pair, flush, straight, trio, straight flush (standard 3-card order, where a flush is more common than a straight so it ranks lower). Confirm with the owner whether to keep the 5-card order (flush above straight) instead. No full house or quads in 3 cards.

## Showdown
- Only bettors are compared. Folded and non-betting players are out.
- Best hand wins. Comparison order: hand rank, main cards, kickers, then suit. **No ties.**
- **Payout:** the winner gets their bet back plus an equal amount from the pot. Losing bets stay in the pot.
- **Only one bettor:** wins automatically with the same payout.
- **Nobody bets, last bettor's turn:**
  - 5 Cards: if the last bettor has a pair or better, he wins the **whole pot**. If not, the round ends with no winner.
  - 3 Cards: the last bettor wins the **whole pot** automatically.

## Turn order
- The winner becomes the **last** bettor next round. In a 10-player game, if player 5 wins, player 6 acts first and player 5 acts last.
- **[DEFAULT]** With no winner, the order stays the same.

## Worked examples (must be unit tests)
1. Pot 20, ante 2. Juan bets 20, pot 40. Pedro bets 10, pot 50. Juan wins: he takes his 20 back plus 20 from the pot. Pot left: 10.
2. Pot 20. Player 1 bets 20 (pot 40). Player 2 bets 40 (pot 80). Player 2 wins: 40 back plus 40. Pot resets to 0 and everyone antes next round.
3. Ante 2, pot 20: legal bets are 2, 4, 6 ... 20. A bet of 22 is illegal. Ante 3: 3, 6, 9 ...
4. 5 Cards, last bettor holds a pair and nobody bet: he wins the whole pot.
