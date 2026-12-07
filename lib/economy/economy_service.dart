import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:galsuu_core/core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalEconomyLedgerStore {
  static const _balanceKey = 'economy.balance';
  static const _streakKey = 'economy.streak';
  static const _bonusKey = 'economy.lastBonusAt';
  static const _refillKey = 'economy.lastRefillAt';
  static const _offlineNetKey = 'economy.offlineNet';
  static const _offlineDayKey = 'economy.offlineDay';

  Future<EconomyWallet> load() async {
    final prefs = await SharedPreferences.getInstance();
    final balance = prefs.getInt(_balanceKey);
    return EconomyWallet(
      balance: balance ?? const EconomyConfig().startingBalance,
      streakDay: prefs.getInt(_streakKey) ?? 0,
      lastBonusAt: _readDate(prefs, _bonusKey),
      lastRefillAt: _readDate(prefs, _refillKey),
    );
  }

  Future<void> save(EconomyWallet wallet) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_balanceKey, wallet.balance);
    await prefs.setInt(_streakKey, wallet.streakDay);
    await _writeDate(prefs, _bonusKey, wallet.lastBonusAt);
    await _writeDate(prefs, _refillKey, wallet.lastRefillAt);
  }

  Future<int> loadOfflineNet(DateTime day) async {
    final prefs = await SharedPreferences.getInstance();
    final savedDay = prefs.getString(_offlineDayKey);
    if (savedDay != _dayKey(day)) return 0;
    return prefs.getInt(_offlineNetKey) ?? 0;
  }

  Future<void> saveOfflineNet(DateTime day, int net) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_offlineDayKey, _dayKey(day));
    await prefs.setInt(_offlineNetKey, net);
  }

  DateTime? _readDate(SharedPreferences prefs, String key) {
    final value = prefs.getString(key);
    return value == null ? null : DateTime.tryParse(value);
  }

  Future<void> _writeDate(
    SharedPreferences prefs,
    String key,
    DateTime? value,
  ) async {
    if (value == null) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, value.toIso8601String());
    }
  }

  String _dayKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

class FirebaseEconomyService implements EconomyRepository {
  FirebaseEconomyService({this.config = const EconomyConfig()});

  final EconomyConfig config;
  final LocalEconomyLedgerStore local = LocalEconomyLedgerStore();
  bool _initialized = false;

  Future<({int balance, int credited})> claimDailyBonus() async {
    if (!await initialize()) {
      throw StateError('Firebase is not configured');
    }
    final result = await FirebaseFunctions.instance
        .httpsCallable('claimDailyBonus')
        .call();
    final data = result.data;
    if (data is! Map || data['balance'] is! int || data['credited'] is! int) {
      throw const FormatException('Invalid daily bonus response');
    }
    return (balance: data['balance'] as int, credited: data['credited'] as int);
  }

  Future<bool> initialize() async {
    if (_initialized) return true;
    try {
      await Firebase.initializeApp();
      await GoogleSignIn.instance.initialize();
      _initialized = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<PlayerAccountProfile?> restoreSession() async {
    if (!await initialize()) return null;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final wallet = await _readWallet(user.uid);
    return _profile(user, wallet);
  }

  @override
  Future<PlayerAccountProfile?> signInWithGoogle() async {
    if (!await initialize()) return null;
    final googleUser = await GoogleSignIn.instance.authenticate();
    final idToken = googleUser.authentication.idToken;
    if (idToken == null) {
      throw StateError('Google Sign-In returned no ID token');
    }
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final result = await FirebaseAuth.instance.signInWithCredential(credential);
    final user = result.user;
    if (user == null) return null;
    final wallet = await _readWallet(user.uid);
    return _profile(user, wallet);
  }

  @override
  Future<void> signOut() async {
    if (!_initialized) return;
    await GoogleSignIn.instance.disconnect();
    await FirebaseAuth.instance.signOut();
  }

  @override
  Stream<EconomyWallet> watchWallet(String uid) {
    if (!_initialized) {
      return Stream<EconomyWallet>.empty();
    }
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((snapshot) {
          final data = snapshot.data();
          final balance = data == null
              ? config.startingBalance
              : data['balance'];
          return EconomyWallet(
            balance: balance is int ? balance : config.startingBalance,
          );
        });
  }

  @override
  Future<PlayerAccountProfile> applyServerBalanceChange({
    required String operation,
    Map<String, Object?> parameters = const {},
  }) async {
    if (!await initialize()) {
      throw StateError('Firebase is not configured');
    }
    final callable = FirebaseFunctions.instance.httpsCallable(operation);
    await callable.call(parameters);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('No authenticated Firebase user');
    return _profile(user, await _readWallet(user.uid));
  }

  Future<EconomyWallet> _readWallet(String uid) async {
    if (!_initialized) return local.load();
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      final data = snapshot.data();
      final balance = data == null
          ? config.startingBalance
          : data['balance'] as int?;
      return EconomyWallet(
        balance: balance ?? config.startingBalance,
        streakDay: data?['dailyStreak'] is int
            ? data!['dailyStreak'] as int
            : 0,
      );
    } catch (_) {
      return local.load();
    }
  }

  PlayerAccountProfile _profile(User user, EconomyWallet wallet) =>
      PlayerAccountProfile(
        uid: user.uid,
        displayName: user.displayName ?? 'Player',
        avatarUrl: user.photoURL,
        wallet: wallet,
      );
}
