# /economy

Wallet, daily bonus, limits, and leaderboard client.

Milestone 6 implementation:
- Pure wallet, daily bonus, refill, offline cap, and table-entry rules in
  `core/lib/economy/economy.dart`.
- Local wallet/session cache in `lib/economy/economy_service.dart`.
- Firebase Auth and Firestore service adapter. Balances are read-only for clients.
- Callable Cloud Functions apply balance changes. Never add Firestore balance
  writes to Flutter code.

Firebase setup:
1. Create a Firebase project and Android app for package `com.galsuu.cardgame`.
2. Supply `android/app/google-services.json` locally. It is ignored by Git.
3. Enable Google Sign-In in Firebase Authentication.
4. Deploy `firestore.rules` and `functions/` with the Firebase CLI.
5. Create/update `economy_config` in Firestore or Remote Config.

The app remains playable offline when Firebase is not configured.
