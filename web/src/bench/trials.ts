// Timed benchmark runs, kept on this device. One run per message and mode: the latest replaces the last.
import { del, get, set } from 'idb-keyval';
import { createStore, useStore } from '../lib/store';
import type { How } from '../data/log';
import type { Source } from '../ai/composer';

export type TrialMode = 'sayahead' | 'typing';

export interface Trial {
  messageId: string;
  mode: TrialMode;
  /** Taps or keystrokes, including the final Speak or Show. */
  taps: number;
  /** From the first tap or keystroke to Speak or Show. */
  millis: number;
  text: string;
  how?: How;
  source?: Source;
  at: number;
}

const KEY = 'sayahead:bench:v1';
const store = createStore<Trial[] | null>(null);

export async function loadTrials(): Promise<void> {
  if (store.get()) return;
  let trials: Trial[] = [];
  try {
    trials = (await get<Trial[]>(KEY)) ?? [];
  } catch {
    // Session-only.
  }
  store.set((prev) => prev ?? trials);
}

export async function addTrial(trial: Omit<Trial, 'at'>): Promise<void> {
  await loadTrials();
  const full: Trial = { ...trial, at: Date.now() };
  const next = [...(store.get() ?? []).filter((t) => !(t.messageId === trial.messageId && t.mode === trial.mode)), full];
  store.set(next);
  await set(KEY, next).catch(() => undefined);
}

export async function clearTrials(): Promise<void> {
  store.set([]);
  await del(KEY).catch(() => undefined);
}

const EMPTY: Trial[] = [];

export function useTrials(): Trial[] {
  return useStore(store) ?? EMPTY;
}

export function trialFor(trials: Trial[], messageId: string, mode: TrialMode): Trial | undefined {
  return trials.find((t) => t.messageId === messageId && t.mode === mode);
}
