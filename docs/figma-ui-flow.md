# Figma UI Flow Reference

Use this note before implementing or redesigning app navigation and screens.
It records the owner's intent and the 23-frame Figma prototype reviewed on
2026-12-06.

## Design reference and intent

Prototype:
<https://www.figma.com/proto/vJPipPCD5FjZnJJRbVidNW/Galsuu-%E2%80%94-Filipino-Card-Games?node-id=6-2&t=FLUMDuT5UWBFVaqZ-1>

Follow the prototype for **screen order, information hierarchy, interaction
flow, and visual direction**. Its AI-generated artwork/design treatments are
not production assets and should not be copied as images. Recreate layouts in
Flutter and source any needed visual, audio, or font assets from the approved,
license-checked sources in `docs/ui-assets.md`; add every used asset to
`ATTRIBUTIONS.md`. The existing CC0 card deck and its attribution should remain
in use.

Visual cues to carry forward: deep green backgrounds, warm cream headings,
muted gold accents, dark brown/charcoal panels, rounded outlined cards, and
clear compact labels. Keep the table/card-room feel tactile and readable rather
than using generic gradients or neon. These are direction, not a requirement to
reproduce every prototype pixel.

## Screen flow

1. **Entry:** branded splash, then Google sign-in or offline play.
2. **Home / game picker:** choose a game and route into solo play or local
   Wi-Fi multiplayer.
3. **Solo setup:** selected game, player count, ante, bot difficulty, and (for
   Pusoy) seat choice, then start the table. The prototype has setup variants
   for 3 Cards, Tongits, Texas Hold'em, and Pusoy as well as the earlier 5/3
   Cards setup.
4. **Game loop:** table, play, and result. The flow-map frame names the 5/3
   Cards showdown/result, Tongits call/challenge/result, Hold'em betting/result,
   and Pusoy arrange/score/match-result loops. The prototype does **not** show
   complete gameplay/table screens for these loops; treat the labels as
   intended flow, not finished UI specifications.
5. **Local Wi-Fi:** host a room or join a nearby room. Include the observed
   empty-room state, room-connection failure/retry, and reconnect state (the
   prototype shows a 30-second seat-hold window).
6. **Account surfaces:** wallet/daily bonus, shop, weekly leaderboard, profile,
   and settings. The leaderboard is marked multiplayer-only. Settings include
   sound, music, haptics, language, account, and sound level.
7. **Wallet interruption:** an out-of-chips screen offers a refill or dismiss.

The 23 frames also contain alternate setups, error/empty states, a shop/account
section cover, and a final flow-map diagram. Some screens are repeated variants,
not additional steps users must traverse.

## Prototype content is not authoritative

Balances, bonuses, refill amounts, shop prices/items, sample player records,
player counts, timers, and sample profile statistics shown in Figma are
illustrative until confirmed in the relevant rules/config documentation. Do
not hard-code them or imply that mock leaderboard/profile data is real. Follow
`AGENTS.md`, `docs/economy.md`, and `docs/open-questions.md` for money and
configurable defaults. Do not add paid purchases based only on the mock shop.

## Current implementation status

- Home and solo setup now follow the Figma's menu hierarchy and visual tokens.
  The app is portrait-locked, uses the bundled licensed typefaces, and retains
  the existing CC0 playing-card artwork.
- All five solo modes route through setup into their offline bot tables. The
  tables share the new header, wallet pill, and phase tracker; Hold'em has
  labeled community-card slots and compact raise choices. Tongits has an
  overlapping selectable hand with an Arrange sort and Auto-meld suggestions,
  plus a timed challenge sheet. Pusoy uses its
  red-felt, gold-rimmed oval table; all 13 cards start in explicit Front (3),
  Middle (5), and Back (5) lanes and can be swapped by tapping two cards or
  dragging one onto another. Clear re-deals the rows, while auto-arrange,
  validity feedback, and the 60-second timeout remain available. Opponent
  cards stay hidden until showdown, where submitted hands appear in three rows
  with engine-backed row comparisons and round/match totals.
- Widget tests cover Pusoy arrangement and showdown layouts, Tongits hand
  arrangement and challenge layouts at 360x640 and 412x915. No Android emulator
  or physical device is connected for manual visual review.
- Wi-Fi rooms, reconnect handling, and the shop, leaderboard, profile, and
  settings flows are not implemented as part of these game screens. Do not
  present them as available features.
- Google sign-in is optional; offline play does not require Firebase setup.
  Signed-in daily bonuses use the `claimDailyBonus` Cloud Function; local bonus
  awards are only used while playing offline.
- Tongits challenge timeout defaults to fold, as confirmed by the owner on
  2026-12-06. See `docs/rules-tongits.md`.

## Implementation guardrails

- All five solo modes currently have offline bot play and a dedicated table
  flow. Keep each mode's status honest if a future change makes any loop
  incomplete.
- Wi-Fi screens in the prototype do not mean Wi-Fi multiplayer is implemented.
  Keep the UI honest about availability until discovery, host/client flow,
  reconnect, and authoritative game actions work.
- Offline play must remain available. Google/Firebase account features are
  optional; do not require a Blaze-plan upgrade or deployed Cloud Functions.
  Keep money server-authoritative wherever online wallet operations are used.
- Keep game rules in the pure game layer, use configuration for tunable values,
  and add focused tests for new behavior.
- Build animations with code and real assets. Do not generate or use AI-made
  images, sounds, or animations. Verify each asset's license and attribution.

## Suggested implementation order

1. Complete the portrait table layouts and PDF-specific timed interactions,
   while keeping all displayed state backed by the game controllers.
2. Verify responsive layouts and accessibility on supported phone sizes, then
   keep the focused widget and game tests current.
3. Add account surfaces and their real local/online states without fabricated
   data or changing unconfirmed economy defaults.
4. Add Wi-Fi screens only alongside working networking and explicit empty,
   error, and reconnect behavior.

## Completion checks

- Main journeys and back navigation work on phone-sized screens, including
  offline entry and the existing 5/3 game.
- Unsupported modes and unavailable network/account features are not
  misrepresented as working.
- Loading, empty, error, and reconnect states are explicit and recoverable.
- Prototype sample values are not silently treated as confirmed rules.
- Every shipped external asset has a verified license and an attribution entry.
