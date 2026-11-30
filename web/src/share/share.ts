// Send a board to another device with a 6-character code. The board (handout vocabulary only,
// never the visit log) is stored in Firestore and can be read for 48 hours. After that the rules
// refuse every read. A TTL deletion policy would need a billing account, so it isn't set up.
// Rules: create once, read by exact code, no listing, no updates (firestore.rules).
import type { VisitBoard } from '../core/models';
import { normalizeBoard } from '../ai/board';
import { firebaseApp } from '../firebase';

/** No 0/O, 1/I/L, 2/Z, 5/S, 8/B: easy to read aloud and to type on a phone. */
export const CODE_ALPHABET = 'ACDEFGHJKMNPQRTUVWXY34679';
export const CODE_LENGTH = 6;
export const SHARE_HOURS = 48;

export class ShareError extends Error {
  constructor(
    readonly reason: 'not-found' | 'offline' | 'failed',
    message: string,
  ) {
    super(message);
  }
}

export function makeCode(random: (n: number) => Uint8Array = (n) => crypto.getRandomValues(new Uint8Array(n))): string {
  const out: string[] = [];
  while (out.length < CODE_LENGTH) {
    for (const byte of random(CODE_LENGTH * 2)) {
      // Rejection sampling keeps every character equally likely.
      if (byte < 250 && out.length < CODE_LENGTH) out.push(CODE_ALPHABET[byte % CODE_ALPHABET.length]);
    }
  }
  return out.join('');
}

export function normalizeCode(input: string): string {
  return input.toUpperCase().replace(/[^A-Z0-9]/g, '');
}

export function isValidCode(code: string): boolean {
  return code.length === CODE_LENGTH && [...code].every((c) => CODE_ALPHABET.includes(c));
}

/** "K7P3QX" -> "K7P 3QX". */
export function formatCode(code: string): string {
  return `${code.slice(0, 3)} ${code.slice(3)}`;
}

async function firestore() {
  const lite = await import('firebase/firestore/lite');
  return { lite, db: lite.getFirestore(firebaseApp()) };
}

export async function shareBoard(board: VisitBoard): Promise<{ code: string; expiresAt: number }> {
  if (!navigator.onLine) throw new ShareError('offline', 'You are offline. Sharing needs the internet.');
  const { lite, db } = await firestore();
  // A few minutes of margin so a fast clock never breaks the 48-hour rule.
  const expiresAt = Date.now() + SHARE_HOURS * 3600_000 - 5 * 60_000;
  for (let tries = 0; tries < 4; tries++) {
    const code = makeCode();
    try {
      await lite.setDoc(lite.doc(db, 'shares', code), {
        boardJson: JSON.stringify(board),
        createdAt: lite.serverTimestamp(),
        expiresAt: lite.Timestamp.fromMillis(expiresAt),
        v: 1,
      });
      return { code, expiresAt };
    } catch (error) {
      // permission-denied here usually means the code is taken (creates can't overwrite).
      if ((error as { code?: string }).code !== 'permission-denied') {
        throw new ShareError('failed', 'The board couldn’t be shared. Try again in a moment.');
      }
    }
  }
  throw new ShareError('failed', 'The board couldn’t be shared. Try again in a moment.');
}

export async function fetchSharedBoard(code: string): Promise<VisitBoard> {
  if (!navigator.onLine) throw new ShareError('offline', 'You are offline. Opening a code needs the internet.');
  const { lite, db } = await firestore();
  let snapshot;
  try {
    snapshot = await lite.getDoc(lite.doc(db, 'shares', code));
  } catch (error) {
    // The rules refuse reads of expired shares, so an old code looks the same as an unknown one.
    if ((error as { code?: string }).code === 'permission-denied') {
      throw new ShareError('not-found', 'That code has expired or doesn’t exist.');
    }
    throw new ShareError('failed', 'The board couldn’t be opened. Try again in a moment.');
  }
  if (!snapshot.exists()) throw new ShareError('not-found', 'That code has expired or doesn’t exist.');
  const raw = snapshot.data().boardJson;
  if (typeof raw !== 'string') throw new ShareError('failed', 'That shared board is damaged.');
  return normalizeBoard(JSON.parse(raw));
}
