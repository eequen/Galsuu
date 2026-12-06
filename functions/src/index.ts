import {initializeApp} from "firebase-admin/app";
import {getFirestore, FieldValue, Transaction} from "firebase-admin/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";

initializeApp();
const db = getFirestore();

const ECONOMY = {
  startingBalance: 1000,
  firstDailyBonus: 100,
  dailyBonusStep: 50,
  dailyBonusCap: 500,
  bankruptRefill: 300,
  refillCooldownHours: 6,
  offlineWinningsCap: 2000,
};

function uidFromRequest(request: {auth?: {uid: string}}): string {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign in required");
  return request.auth.uid;
}

async function updateBalance(
  uid: string,
  delta: number,
  operation: string,
  metadata: Record<string, unknown>,
): Promise<number> {
  return db.runTransaction(async (transaction: Transaction) => {
    const userRef = db.collection("users").doc(uid);
    const snapshot = await transaction.get(userRef);
    const current = snapshot.exists ? (snapshot.data()?.balance as number) ?? ECONOMY.startingBalance : ECONOMY.startingBalance;
    const next = Math.max(0, current + delta);
    transaction.set(userRef, {
      balance: next,
      updatedAt: FieldValue.serverTimestamp(),
    }, {merge: true});
    await transaction.set(userRef.collection("ledger").doc(), {
      operation,
      delta,
      balanceBefore: current,
      balanceAfter: next,
      createdAt: FieldValue.serverTimestamp(),
      ...metadata,
    });
    return next;
  });
}

export const claimDailyBonus = onCall(async (request) => {
  const uid = uidFromRequest(request);
  return db.runTransaction(async (transaction) => {
    const userRef = db.collection("users").doc(uid);
    const snapshot = await transaction.get(userRef);
    const data = snapshot.data() ?? {};
    const now = new Date();
    const dayKey = now.toISOString().slice(0, 10);
    if (data.lastBonusDay === dayKey) {
      return {balance: data.balance ?? ECONOMY.startingBalance, credited: 0};
    }
    const streak = (data.dailyStreak as number | undefined) ?? 0;
    const credited = Math.min(
      ECONOMY.dailyBonusCap,
      ECONOMY.firstDailyBonus + streak * ECONOMY.dailyBonusStep,
    );
    const balance = (data.balance as number | undefined) ?? ECONOMY.startingBalance;
    const nextBalance = balance + credited;
    transaction.set(userRef, {
      balance: nextBalance,
      dailyStreak: streak + 1,
      lastBonusDay: dayKey,
      updatedAt: FieldValue.serverTimestamp(),
    }, {merge: true});
    return {balance: nextBalance, credited};
  });
});

export const applyOfflineResult = onCall(async (request) => {
  const uid = uidFromRequest(request);
  const net = Number(request.data?.net);
  if (!Number.isInteger(net)) throw new HttpsError("invalid-argument", "net must be an integer");
  if (net >= 0) {
    const amount = await db.runTransaction(async (transaction) => {
      const userRef = db.collection("users").doc(uid);
      const snapshot = await transaction.get(userRef);
      const data = snapshot.data() ?? {};
      const dayKey = new Date().toISOString().slice(0, 10);
      const already = data.offlineWinDay === dayKey
        ? (data.offlineWins as number | undefined) ?? 0
        : 0;
      const remaining = Math.max(0, ECONOMY.offlineWinningsCap - already);
      const credited = Math.min(net, remaining);
      const balance = (data.balance as number | undefined) ?? ECONOMY.startingBalance;
      transaction.set(userRef, {
        balance: balance + credited,
        offlineWinDay: dayKey,
        offlineWins: already + credited,
        updatedAt: FieldValue.serverTimestamp(),
      }, {merge: true});
      return credited;
    });
    return {credited: amount};
  }
  const balance = await updateBalance(uid, net, "offlineLoss", {net});
  return {credited: net, balance};
});

export const refillBankruptWallet = onCall(async (request) => {
  const uid = uidFromRequest(request);
  const lowestAnte = Number(request.data?.lowestAnte);
  if (!Number.isInteger(lowestAnte) || lowestAnte <= 0) {
    throw new HttpsError("invalid-argument", "lowestAnte must be positive");
  }
  return db.runTransaction(async (transaction) => {
    const userRef = db.collection("users").doc(uid);
    const snapshot = await transaction.get(userRef);
    const data = snapshot.data() ?? {};
    const balance = (data.balance as number | undefined) ?? ECONOMY.startingBalance;
    if (balance >= lowestAnte) return {balance, refilled: false};
    const lastRefill = data.lastRefillAt?.toDate?.() as Date | undefined;
    if (lastRefill &&
        Date.now() - lastRefill.getTime() <
          ECONOMY.refillCooldownHours * 60 * 60 * 1000) {
      return {balance, refilled: false};
    }
    const next = balance + ECONOMY.bankruptRefill;
    transaction.set(userRef, {
      balance: next,
      lastRefillAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    }, {merge: true});
    return {balance: next, refilled: true};
  });
});
