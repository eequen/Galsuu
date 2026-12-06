# WiFi Multiplayer

- **Host-authoritative:** one phone shuffles, deals, validates actions, and decides winners. Clients only receive their own hidden cards and public information.
- **Discovery:** Android NSD (mDNS), with manual IP and room code as fallback.
- **Protocol:** WebSocket, JSON messages with a version number. Message types: `join`, `state`, `action`, `reveal`, `result`, `ping`.
- **Reconnect:** a dropped player has 30 seconds to rejoin. After that, a bot takes the seat (or the player auto-folds). Never pause the table forever.
- **Seat limits:** 5 Cards up to 10, 3 Cards up to 17, Tongits 3, Hold'em up to 9, Pusoy 4.
- The host can fill empty seats with bots.
- Remote players are `RemotePlayer` implementations of the `Player` interface, so the engine does not know the difference.
- Results go to the economy layer under the rules in `economy.md` (all clients confirm, capped swing).

## Tests
Hidden cards never appear in another client's messages, reconnect and timeout, host leaving, malformed or out-of-turn actions rejected, version mismatch.
