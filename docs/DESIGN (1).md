# DESIGN.md: Galsuu UI implementation guide

How to build the Galsuu UI in the Flutter + Flame app. Read this before any UI work. Game rules live in `docs/rules-*.md`, asset sources in `docs/ui-assets.md`. If this file conflicts with `AGENTS.md`, `AGENTS.md` wins. **If the design conflicts with the game rules, the rules win** (section 8 lists the known conflicts).

## 0. Sources and precedence

| Source | Covers | Priority |
|---|---|---|
| `docs/design/Galsuu_Card_Tables.pdf` (put the owner's PDF here) | Card design, table layout, all five game flows | **Newest. Wins for cards and tables.** |
| Figma file `vJPipPCD5FjZnJJRbVidNW` | Menus, account screens, tokens, base components | Wins for menus and account. Its landscape table frames are **superseded** by the PDF. |
| `docs/rules-*.md` | Game logic, payouts, limits | Wins over both for behavior |

Figma: https://www.figma.com/design/vJPipPCD5FjZnJJRbVidNW/Galsuu-%E2%80%94-Filipino-Card-Games
Prototype: https://www.figma.com/proto/vJPipPCD5FjZnJJRbVidNW/Galsuu-%E2%80%94-Filipino-Card-Games?node-id=6-2

Node IDs below (like `6:27`) let you pull exact layout with the Figma tools. Use `get_design_context` on a node before building that screen, and treat its output as a reference to adapt, not code to paste. It is React/Tailwind-shaped, so translate it to Flutter.

## 1. Status of the design

1. **Tables are now portrait.** The PDF lays every table out as a portrait phone screen. The older Figma table frames (915x412 landscape: `8:2`, `8:64`, `8:171`, `8:283`, `8:508` and their showdown/result frames) are superseded. **Lock the whole app to portrait [DEFAULT].** Confirm with the owner.
2. **Legacy Figma frames to ignore:** `2:2`, `2:41`, `2:66`, `2:102`, `2:120` (390x844 early draft with "COINS" and "TAPAT"). Money is pesos (₱), never coins.
3. **Still valid from Figma:** all Menus page screens, the Design System tokens and components, and the Pusoy **natural banner** idea (`8:607`), which the PDF does not cover. Rebuild the natural banner in portrait using the card spec below.
4. **No Figma variables exist.** Colors are hardcoded hex. Use the tokens in section 2.
5. Sample data in the PDF (Mia, Jay, Ana, Leo, Kent) is placeholder only.
6. **The 3 Cards hand ladder, 5 Cards betting buttons, and result amounts in the PDF do not match the owner's rules.** See section 8. Build the UI shell from the PDF, and take behavior from the engine.

## 2. Design tokens

Define once as a Flutter `ThemeExtension` (for example `GalsuuTheme`). **No hex values inside widgets.**

### UI colors (from Figma)

| Token | Hex | Use |
|---|---|---|
| `felt/deep` | #123C2E | Table felt, secondary buttons, panels |
| `felt/dark` | #0B281F | Screen background |
| `felt/muted` | #557A62 | Inactive indicators |
| `oxblood` / wine | #702B35 | Card back, fold, danger actions |
| `cream` | #E9DDBF | Primary text |
| `brass` | #B18A45 | Primary actions, borders, winnings |
| `ink` | #171713 | Seats, panels, pills, dark text |
| `wood` | #553725 | Rails, own seat, control borders |
| `text/primary` | #E9DDBF | Text on felt |
| `text/secondary` | #B7AD96 | Labels, hints |
| `status/win` | #91B78B | Win states |
| `status/danger` | #C66B68 | Loss, errors |

### Card colors (from the PDF)

| Token | Hex | Use |
|---|---|---|
| `card/ivory` | #F4ECD6 | Card face |
| `card/red` | #9A2430 | Hearts and diamonds |
| `card/black` | #1A1814 | Spades and clubs |
| `card/brass` | #B8924A | Court-card frame, card edges |

`card/brass` (#B8924A) and UI `brass` (#B18A45) are almost the same. Keep both tokens for now. Ask the owner whether to merge them.

### Typography (Google Fonts, bundled in `assets/fonts`)
- **Bree Serif:** display, screen titles, wordmark, and **card rank indexes**.
- **Inter** (Regular, Medium, Bold): body and buttons.
- **Roboto Mono** (Regular, Bold): money, pot, labels, status pills, phase tracker. Money is always Roboto Mono Bold with a `₱` prefix and thousands separators.

### Spacing and shape
4 px base (4, 8, 12, 16, 20, 24, 32, 48). Radii: buttons 12, panels 12 to 18, pills fully rounded, seats and avatars circular, cards about 7% of card width. Minimum touch target 48 px (enlarge the hit area without changing the look). Typographic punctuation in UI copy: use ’ and “ ” (for example Hold’em).

## 3. Screen scaling

- Portrait only **[DEFAULT]**. Design width 412 dp (the Menus frames). Build with responsive Flutter layout, respecting safe areas. Do not draw the fake status bar or gesture bar from the frames.
- Table screens use the same vertical stack on every game: top bar, phase tracker, felt, hand tray, action bar (section 5). The felt takes the leftover height. Test on 360x640, 412x915, and tall 20:9 phones.

## 4. The card (from the PDF)

One deck, every game: 52 cards, no jokers. "Ivory face, wine back, brass edge."

### 4.1 Anatomy
1. **Rank index:** Bree Serif at **34% of card width**, top-left.
2. **Corner suit:** repeats directly under the index.
3. **Centre suit:** one large suit symbol. **Aces grow to 62%** of card width.
4. **Mirrored index:** rotated 180° in the bottom-right, so it stays readable in a fan.
5. **Court frame:** J, Q, K get a thin brass hairline frame inside the edge. (No illustrated court faces in this design.)

Number cards 2 to 10 follow the same anatomy with the centre suit only (no pip layouts). `10` stays two digits inside the 34% index.

### 4.2 How to render [DEFAULT]
- **Draw cards in code** with a `CustomPainter` (or Flame `PositionComponent`) from the anatomy above. This keeps one design for every size and avoids 52 raster assets.
- **Do not use font glyphs for the suits.** Fallback fonts differ by device. Bundle four vector suit paths (spade, heart, diamond, club) as `Path` data or SVG, from the owner's files or a CC0 source in `docs/ui-assets.md`. Record the source in `ATTRIBUTIONS.md`.
- **Cache** each card as a `ui.Image` per size bucket (LG, MD, SM, XS) and reuse it, so the tables hold 60 fps. Re-render only when the theme (for example the 4-color option) changes.
- If the owner later supplies illustrated court faces, add them as an optional layer on J, Q, K.

### 4.3 Suits and colors
Spades and clubs: `card/black`. Hearts and diamonds: `card/red`. Add a **4-color option** in Settings (off by default): spades black, hearts red, diamonds blue, clubs green.

### 4.4 Sizes (5:7 ratio)

| Size | Width x height | Use |
|---|---|---|
| LG | 112 x 157 | Showdown, result, winning hand |
| MD | 64 x 90 | Your hand tray |
| SM | 44 x 62 | Opponent reveals, Pusoy rows |
| XS | 30 x 42 | Mini hands next to seats, tabs |

When the tray holds 3 or fewer cards (3 Cards, Hold’em hole cards), the PDF shows them larger than MD. Scale up to about 1.2x MD, but never wider than the available space.

### 4.5 Card backs
Three backs, each with a circular "G" monogram medallion in a brass ring, a brass inner border, and a diamond-lattice edge pattern:
- **Classic Red** (wine, default, equipped on a new account)
- **Felt Green** (shop, ₱120)
- **Brass Brown** (shop, ₱120)

If the owner exports back images to `/assets/owner/`, use those. Otherwise paint them in code to match.

### 4.6 States

| State | Look |
|---|---|
| Idle | Plain card |
| Selected | Raised **14 px**, brass outline |
| Dimmed | Folded or unusable, about 45% with a grey-green tint |
| Winning | Brass glow, pulsing |
| Face-down | Card back |
| Empty slot | Dashed brass outline, a drop target |

Also add `dragging` (scale 1.08, stronger shadow) for Pusoy. Soft contact shadow under every card (offset 2 px down, blur 4, 25% ink).

### 4.7 Hand layouts

| Game | Layout |
|---|---|
| 5 Cards | 5 across, no overlap |
| 3 Cards | 3 across, no overlap |
| Tongits | Up to 13 cards, **overlapped**, always showing the index strip. The visible strip must be at least `0.34 * cardWidth + 4`. Meld cards use SM or XS, side by side |
| Hold’em | 2 hole cards in the tray. Board of 5 slots that fill in: flop (3), turn, river. Empty slots are dashed |
| Pusoy | Rows from top to bottom: **front 3, middle 5, back 5** (pyramid look). The tray holds 13 unplaced cards in two rows |

### 4.8 Card motion

| Action | Spec |
|---|---|
| Shuffle | Riffle: two halves interleave over about 900 ms, bridge, square up |
| Deal | One card at a time, clockwise, 220 ms each with a 60 ms stagger, ease-out, random rotation within ±2°. Your cards land face-up in the tray (5 Cards) or face-down (3 Cards) |
| Flip | Scale X to 0 and back over 260 ms, swap the face at the midpoint |
| Select | Raise 14 px over 120 ms |
| Play, discard, sapaw | Arc to the target over 280 ms and settle |
| Chips to pot | 400 ms with slight scatter, one sound per stack |
| Pot to winner | 600 ms slide, then brass particles |
| Showdown reveal | Row by row, 150 ms between hands |
| Natural (Pusoy) | Full-width brass banner, card fan, 200 ms shake, particles |

Respect a "Reduce motion" setting (shorter durations, no shake or particles). Pool components. Sound cues are in `docs/ui-assets.md`.

## 5. Common table anatomy (every game)

1. **Top bar:** small label (game and table name, or round counter), a large Bree Serif title that names the current moment ("Ante up.", "Your move.", "Flop."), a subtitle line (pot, amount to call, stack info), and the **wallet pill** on the right (the same ₱ balance as the Wallet screen).
2. **Phase tracker:** five steps in a row. Finished steps are outlined, the live step is filled brass, future steps are dim.
3. **Seats:** circular avatar (initials), name, stack, status tag, and a mini hand (XS cards). The player to act gets a **brass ring**. A folded seat dims.
4. **Felt and pot:** pot, deck, discard pile, or board in the centre so every player reads the same thing.
5. **Hand tray:** your cards at full size at the bottom, within thumb reach. Tapped cards raise 14 px. A **live hand label** sits at the top right of the tray (for example "TWO PAIR · QUALIFIES").
6. **Action bar:** one brass primary, one wine danger action (fold), one ink secondary. **Never more than three buttons.** Disabled buttons are at 45% opacity with "WAITING…" text where it is not your turn.

**Seat states and tags:** to act (brass ring), waiting, folded (dim, "FOLD" tag), all-in ("ALL-IN" brass tag), dealer or banker (small cream "D" badge), reconnecting (wine tag with a countdown such as `0:24`). Action tags that appear under seats: `CHECK`, `FOLD`, `CALL ₱20`, `BET ₱20`, `ALL-IN ₱120`, `AFTER YOU`, `SB ₱5`, `BB ₱10`.

**Phase trackers per game:**

| Game | Phases |
|---|---|
| 5 Cards | ANTE, DEAL, BET, SHOW, RESULT |
| 3 Cards | SEAT, DEAL, PEEK, SHOW, RESULT |
| Tongits | DEAL, DRAW, MELD, CALL, RESULT |
| Hold’em | PRE, FLOP, TURN, RIVER, SHOW |
| Pusoy | DEAL, ARRANGE, REVEAL, SCORE, NEXT |

## 6. Game screens (PDF flows)

Build each game as its own table screen with the phases above. Amounts, legal actions, and winners come from the engine.

### 6.1 5 Cards (2 to 10 players)
- **Ante and deal:** ante chips fly from each seat to the pot. Cards deal one at a time clockwise and land face-up in your tray. Show "DEALING 3 / 5" and dashed empty slots. A dealer marker sits at the dealing seat.
- **Bet:** earlier players show their move as a tag. Your hand label reads "TWO PAIR · QUALIFIES" or "NO PAIR · AUTO-FOLD".
- **Showdown:** players still in turn cards over, one row at a time. Pairs glow brass. A hand with no pair is marked "NO PAIR". Folded players' hands stay hidden ("MI · LE FOLDED"). Button: SEE RESULT.
- **Result:** the winning five stay on show with a brass glow, a large brass "+₱" amount, "NET +₱N AFTER YOUR ₱N IN", a ledger (PLAYER, HAND, NET), a weekly rank change pill ("WEEKLY RANK #12 → #11"), and LEAVE TABLE / PLAY AGAIN (same table and stake).

### 6.2 3 Cards (2 to 17 players)
- **Seat ring:** seats become a **ring of avatars** (no names or stacks on the ring). Pot and deck stay in the middle. Your three cards are dealt face-down. Button: PEEK AT CARDS.
- **Peek and decide:** your hand flips and a **rank ladder** with only three steps (**TRIO, PAIR, HIGH**, highest first) shows where it sits. Folded avatars fade, players still in get a brass ring. Action tags stack in the centre ("SBA · ₱10", "NICO · ₱10", "9 FOLDED") instead of crowding the ring.
- **Showdown:** only players still in turn over. The winner's row has a brass frame. **Folded players collapse into one line** ("9 PLAYERS FOLDED · HANDS STAY HIDDEN").
- **Result:** winning hand large and glowing, net win in brass, then a ledger where folded players are **grouped** ("9 PLAYERS Folded −₱5 each") so the list stays short at big tables.
- The ring must work for 17 seats at 412 dp. Avatars are about 28 px.

### 6.3 Tongits (3 players)
- **Draw:** two opponents on top with card counts and their melds. Stock (with count) and discard pile in the centre. Your melds area below, dashed while empty. Your hand overlaps and shows a live point total ("75 PTS"). Buttons: DRAW STOCK and **TAKE <card>** with a hint ("RUN 6-7-8 HEARTS"). The cards that would complete the run are ringed in brass.
- **Meld and sapaw:** your laid-down run appears in front of you. A raised card that fits an opponent's meld gives that meld a **dashed brass target** with the label "SAPAW 3♣ HERE". Buttons: DISCARD and SAPAW <card>.
- **Call and challenge:** when an opponent calls Draw, a **sheet** takes over with a **10-second timer**. It compares your points with "?? pts", and offers FOLD (shows the loss, for example −₱20) and CHALLENGE.
- **Result:** every hand that stayed in is revealed, lowest points highlighted. A folded player's cards are never shown ("HAND NOT SHOWN"). Net amounts appear under the winner. Buttons: LEAVE TABLE, NEXT HAND.

### 6.4 Texas Hold’em (2 to 9 players)
- **Pre-flop:** blinds posted (SB and BB tags), dealer "D" badge, five **dashed board slots** labeled FLOP, FLOP, FLOP, TURN, RIVER. Your hand label shows the starting hand ("ACE-KING · UNSUITED").
- **Flop, turn, river:** cards turn over (the flop together). Your made hand is read out under your cards ("PAIR OF KINGS", "THREE OF A KIND · KINGS"), and the cards that make it are ringed in brass. When raising is allowed, **quick-bet chips** appear above the action bar: ½ POT, POT, ALL-IN. An all-in seat shows its tag and chips in front.
- **Showdown:** hole cards flip, the winner's best five glow brass on the board and in the hand, and **every other card dims**. Folded seats become one grey line. Buttons: LEAVE TABLE, NEXT HAND.

### 6.5 Pusoy (4 players, 12 rounds)
- **Deal:** all 13 cards arrive unsorted in two rows. A large **60-second timer** starts. The banker marker sits on the banker's seat. Buttons: AUTO-ARRANGE, START ARRANGING.
- **Arrange:** three rows: **Front 3, Middle 5, Back 5**. Each row names its hand live ("STRAIGHT · SEVEN TO JACK"). Opponent status chips (READY, ARRANGING). A validity banner is **brass when Back ≥ Middle ≥ Front**, and **wine with "FOUL"** otherwise. UNPLACED count, buttons CLEAR and CONFIRM ARRANGEMENT. Dragging uses the `dragging` state, and the foul rule comes from the engine.
- **Reveal:** rows turn over one at a time (tabs FRONT, MIDDLE, BACK). Players sorted strongest first, each showing points for that row (+3, +1, −1, −3). Button: REVEAL BACK ROW.
- **Round score:** table PLAYER, FRONT, MID, BACK, TOTAL. Total converts to pesos ("+₱30 · 3 POINTS × ₱10"). The next banker is named before you continue. A "MATCH SO FAR · 3 OF 12" strip shows running totals. Button: NEXT ROUND · 4 / 12.
- **Match result:** after round 12, standings with the banker count (×3) and net, your round-by-round points strip (green or wine chips), and weekly rank change. Buttons: BACK TO LOBBY, REMATCH (same four seats).
- **Point value** is the table ante (₱10 in the PDF). Row points are pairwise (win +1, lose −1 against each opponent), which gives the +3/+1/−1/−3 spread for four players.
- **Naturals:** keep the natural banner from Figma (`8:607`), rebuilt in portrait. It skips the Arrange phase.

## 7. Components

Build these in `/ui/components` with a preview screen that shows every state. Figma Design System node IDs are in brackets.

| Component | Spec |
|---|---|
| `GalsuuButton` | Primary (brass fill, ink text), danger (wine fill, cream text), secondary (ink fill, cream text, thin border), disabled (45%). Radius 12, label Roboto Mono Bold uppercase. [`9:518` to `9:524`] |
| `PlayingCard` | Section 4, with all states |
| `CardBack` | Section 4.5 |
| `HandFan` / `HandRow` | Layouts from 4.7, with overlap and raise logic |
| `SeatAvatar` | Circular, initials, brass ring when to act, dims when folded, "D" badge, status tag, mini hand |
| `ActionTag` | Small pill under a seat or in the centre stack |
| `PhaseTracker` | Five steps (section 5) |
| `PotDisplay` | Label, large amount, and a stack of chips (brass, cream, wine). [`5:110`] |
| `MoneyPill` | Wallet pill, animated count. [`5:108`] |
| `ActionBar` | Up to three buttons, section 5 |
| `QuickBetChips` | ½ POT, POT, ALL-IN (Hold’em), and ×1, ×2, ×3 selector (5/3 Cards, see section 8). [`9:547`] |
| `RankLadder` | Three-step ladder (TRIO, PAIR, HIGH) with your rank highlighted (3 Cards) |
| `LedgerTable` | PLAYER, HAND, NET rows, with a grouped "N PLAYERS Folded" row |
| `ChallengeSheet` | Tongits call sheet with a 10-second `TimerRing`. [`9:550`] |
| `ArrangementRow` | Pusoy row with live hand name and drop slots |
| `ValidityBanner` | Brass valid or wine foul |
| `GalsuuDialog`, `Toast`, `Toggle`, `Slider`, `TabBar`, `LeaderboardRow`, `ShopItemCard` | From the Figma Design System. [`9:552`, `9:555`, `9:557`, `9:559`, `9:562`, `9:565`, `9:568`] |

## 8. Where the PDF disagrees with the game rules

The engine and `docs/rules-*.md` decide behavior. Build the PDF's look, but with the rule-correct content:

| Area | PDF shows | Rules say | What to build |
|---|---|---|---|
| 5 / 3 Cards actions | FOLD, CALL ₱20, RAISE | Players **fold or bet** a multiple of the ante, up to the pot. All-in equals the pot. No call or raise | Action bar: **FOLD**, **BET ₱N** (primary), and the `×1 ×2 ×3 / ALL-IN` selector (section 7). Subtitle reads "Pot ₱65 · bet up to ₱65", not "₱20 to call" |
| 5 / 3 Cards winner payout | "You win ₱85" (the whole pot) | Winner gets their bet back plus an equal amount from the pot. Leftover stays in the pot. Only the last bettor with nobody betting takes the whole pot | Result shows the engine's payout, the pot left over ("POT LEFT ₱N · carries over"), and the "you bet last next round" marker |
| 5 / 3 Cards ante | ANTE phase every round | Ante is collected only when the pot is too low (`pot < ante * players * 2`, a [DEFAULT]) | When no ante is taken, show the ANTE step as skipped and the subtitle "Pot carries ₱N" |
| 5 / 3 Cards losers | Ledger lists net per player | Losing bettors lose their bet, folders lose only their ante, and the pot may keep money | Ledger values come from the engine |
| 3 Cards rank ladder | TRAIL, PURE RUN, RUN, FLUSH, PAIR, HIGH | **Confirmed: 3 Cards has only high card, pair, trio** | Ladder shows **TRIO, PAIR, HIGH** only. Drop PURE RUN, RUN, and FLUSH everywhere (ladder, ledger, hand labels, showdown text). Label a trio "TRIO · QUEENS", not "TRAIL" |
| 3 Cards peek | Tap PEEK AT CARDS before deciding | Rules do not mention peeking | Build it as a UI step. Ask whether betting without peeking is allowed |
| Tongits stake | ₱20 stake, fold loses it | Default payout: loser pays the ante, with bonus multipliers in config | Use the engine's payout. Show the fold cost from the engine |
| Pusoy scoop and foul | Not shown | Scoop bonus and foul rules in `rules-pusoy.md` | Show a SCOOP column value in the round score and a FOUL chip, as the PDF already has the SCOOP header in the Figma scoreboard |

## 9. Menus and account (Figma Menus page `6:2`)

Splash `6:3`, Google sign-in `6:13`, Home `6:27`, Solo Setup (generic `6:75` and per-game `9:253`, `9:308`, `9:363`, `9:418`), Pusoy seat choice `6:130`, WiFi host `6:152`, WiFi join `6:185`, Wallet and daily bonus `9:2`, Shop `9:26`, Leaderboard `9:71`, Profile `9:123`, Settings `9:160`, bankrupt dialog `9:196`, reconnect dialog `9:209`, loading `9:223`, error `9:230`, empty `9:241`. Flow: prototype page `9:477`.

- **Solo setup player counts follow the rules:** 5 Cards 2 to 10, 3 Cards 2 to 17, Tongits 3, Hold’em 2 to 9, Pusoy 4. The Figma shows chips 2 to 10 on every variant, so limit or extend them per game.
- Table entry locks (balance below 20x the ante) show a locked state with the required amount.
- The offline-earnings meter appears on setup and result screens (solo only).
- Shop card backs use the three backs from section 4.5, and prices come from the economy config.
- Known Figma menu gap: no 17-seat or ring preview in 3 Cards setup. Use the ring from section 6.2.

## 10. Open questions raised by the design

Add these to `docs/open-questions.md`:
1. **Portrait only?** The PDF is portrait. Confirm the whole app locks to portrait (the earlier Figma tables were landscape).
2. **5 / 3 Cards buttons:** should the design change to FOLD / BET to match the rules (recommended), or are call and raise part of your game after all?
3. **3 Cards peek:** can a player bet without peeking?
4. **Brass:** merge `card/brass` (#B8924A) with UI `brass` (#B18A45)?
5. **Court cards:** keep plain framed J, Q, K, or add illustrated faces later?

## 11. Flutter structure

```
/ui
  /theme          GalsuuTheme (tokens), text styles
  /components     buttons, pills, seats, tags, tracker, dialogs
  /cards          CardPainter, CardCache, CardBack, HandRow, HandFan
  /tables         one table screen per game (shared TableScaffold)
  /screens        menus and account screens
  /effects        particles, shake, chip animation
```

- Tables share a `TableScaffold` (top bar, phase tracker, felt slot, hand tray, action bar). Each game fills the slots.
- Use Flame for card motion and particles on the felt, with Flutter widgets for text and buttons so text stays crisp.
- The UI reads state from the engine through a view model (`PlayerView`, `legalActions`). It never contains game rules.
- Every user-facing string goes through the localization file. Keep Filipino terms where natural ("Tara, laro!", sapaw, pusoy).

## 12. Acceptance checklist

Per screen, before committing:
- [ ] Matches the PDF (tables) or Figma (menus) in structure and tokens.
- [ ] Uses only theme tokens (no inline hex or font sizes).
- [ ] Cards follow the anatomy, sizes, states, and layouts in section 4. No glyph-only placeholder cards remain.
- [ ] Suits are vector paths, not font glyphs.
- [ ] Behavior and amounts come from the engine, and section 8 conflicts are handled.
- [ ] Action bar has at most three buttons.
- [ ] Touch targets are at least 48 px, with default, pressed, and disabled states.
- [ ] Works at 360x640 and on tall phones, with safe areas. The 3 Cards ring works with 17 seats.
- [ ] Animations hold 60 fps on a mid-range device, and "Reduce motion" works.
- [ ] Widget or golden tests exist for card states and components.
- [ ] New assets are listed in `ATTRIBUTIONS.md`.
- [ ] `dart analyze` and tests pass, committed in small steps per `AGENTS.md`.
