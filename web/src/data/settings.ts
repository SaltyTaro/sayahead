// Small per-device preferences in localStorage.
import { createStore, useStore } from '../lib/store';

export interface Settings {
  voiceURI?: string;
  /** Speech rate, 0.7 to 1.3. */
  rate: number;
}

const KEY = 'sayahead:settings:v1';

function read(): Settings {
  try {
    const raw = localStorage.getItem(KEY);
    if (raw) return { rate: 1, ...(JSON.parse(raw) as Partial<Settings>) };
  } catch {
    // Defaults.
  }
  return { rate: 1 };
}

const store = createStore<Settings>(typeof localStorage === 'undefined' ? { rate: 1 } : read());

export function updateSettings(patch: Partial<Settings>) {
  store.set((s) => ({ ...s, ...patch }));
  try {
    localStorage.setItem(KEY, JSON.stringify(store.get()));
  } catch {
    // Not persisted.
  }
}

export function settings(): Settings {
  return store.get();
}

export function useSettings(): Settings {
  return useStore(store);
}
