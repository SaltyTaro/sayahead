// What the person said in a visit. Kept only on this device; never shared, never sent to the cloud.
import { del, get, set } from 'idb-keyval';
import { createStore, useStore } from '../lib/store';

export type How =
  | 'immediate' // Stop / Wait, no model
  | 'tiles' // the tiles-only sentence, no model
  | 'typed' // typed and spoken as typed, no model
  | 'draft'; // a model draft, possibly edited

export interface LogEntry {
  id: string;
  at: number;
  text: string;
  how: How;
  /** Where a draft came from. */
  source?: 'on-device' | 'cloud';
  edited?: boolean;
  /** Spoken aloud, or only shown on screen. */
  shown?: boolean;
  /** Taps (and keystrokes) from the first tap of the message to Speak or Show. */
  taps?: number;
  /** Time from that first tap to Speak or Show. */
  millis?: number;
}

const key = (visitId: string) => `sayahead:log:${visitId}`;
const store = createStore<Record<string, LogEntry[]>>({});

export async function loadLog(visitId: string): Promise<void> {
  if (store.get()[visitId]) return;
  let entries: LogEntry[] = [];
  try {
    entries = (await get<LogEntry[]>(key(visitId))) ?? [];
  } catch {
    // Session-only log.
  }
  store.set((all) => ({ ...all, [visitId]: entries }));
}

export async function addLog(visitId: string, entry: Omit<LogEntry, 'id' | 'at'>): Promise<void> {
  const full: LogEntry = { id: crypto.randomUUID(), at: Date.now(), ...entry };
  const entries = [...(store.get()[visitId] ?? []), full];
  store.set((all) => ({ ...all, [visitId]: entries }));
  await set(key(visitId), entries).catch(() => undefined);
}

export async function clearLog(visitId: string): Promise<void> {
  store.set((all) => ({ ...all, [visitId]: [] }));
  await del(key(visitId)).catch(() => undefined);
}

const EMPTY: LogEntry[] = [];

export function useLog(visitId: string): LogEntry[] {
  return useStore(store)[visitId] ?? EMPTY;
}
