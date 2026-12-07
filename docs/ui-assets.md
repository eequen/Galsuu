# UI, Visuals, Audio, Assets

## Look
Real casino and card-room feel. No generic gradients, stock neon, or template layouts. Flashy but physical: felt textures, wood rails, real card faces, weight and motion that feel handmade.

## Cards
- Real card faces and backs from the sources below. Large and readable on phones. Optional 4-color deck.

## Animations (coded with the real card images)
Riffle shuffle, bridge, fan out, deal to each seat with slight random rotation, card flip, chips sliding to the pot, pot collection to the winner, win burst with particles, screen shake on all-ins, special effect for Pusoy naturals. Target 60 fps on mid-range devices.

## Audio
Shuffle, deal, flip, chip stack, all-in, win, lose, natural or special hand, button click, ambient room tone. Music and sound toggles and volume sliders. Preload and pool audio for zero latency. Haptics: light on deal, stronger on a big win.

Tongits round entry and re-deals use a coded riffle/bridge shuffle followed by
a deal animation, with locally bundled CC0 shuffle and deal recordings.

## Screens
Splash, Google login, home (game picker), solo setup (players, ante, difficulty, seat for Pusoy), WiFi lobby (host or join), table, results, wallet and shop, leaderboard, settings.

See [`figma-ui-flow.md`](figma-ui-flow.md) for the reviewed prototype flow and
implementation guardrails. Treat its artwork and sample economy/profile data as
reference only, not production assets or confirmed values.

## Language
English with Filipino terms where natural. Keep strings in a localization file so Tagalog can be added.

## Approved asset sources (no AI generation)

**Cards and visuals**
- Kenney.nl (CC0 playing cards, UI)
- OpenGameArt.org (check each license)
- Vector Playing Cards by Byron Knoll (public domain)
- Poly Haven and ambientCG (CC0 felt, wood, fabric textures)
- Google Fonts (check each font's license)

**Sound**
- Kenney.nl audio (CC0)
- Freesound.org (prefer CC0, record the author for CC-BY)
- Pixabay and Mixkit (read their license terms)
- Sonniss GameAudioGDC bundles (royalty-free)

**Animation**
- LottieFiles and Rive community files (check each license)
- Everything else is coded: shuffle, deal, chip, and particle effects

Every asset goes in `ATTRIBUTIONS.md` with name, author, URL, license, and where it is used. Verify each license yourself before shipping. If a license is unclear, do not use the asset.
