// Is Gemini Nano usable in this browser? Chrome's Prompt API reports one of four states.
import { createStore, useStore } from '../lib/store';
import { composeModel, TEXT_ONLY } from './models';

export type DeviceState =
  | { kind: 'checking' }
  | { kind: 'no-api' } // this browser has no Prompt API
  | { kind: 'unavailable' } // the API exists, but this device can't run the model
  | { kind: 'downloadable' }
  | { kind: 'downloading'; progress: number }
  | { kind: 'available' }
  | { kind: 'error'; detail: string };

interface LanguageModelGlobal {
  availability(options?: unknown): Promise<'unavailable' | 'downloadable' | 'downloading' | 'available'>;
}

const store = createStore<DeviceState>({ kind: 'checking' });

function api(): LanguageModelGlobal | undefined {
  return (globalThis as { LanguageModel?: LanguageModelGlobal }).LanguageModel;
}

export async function refreshDevice(): Promise<DeviceState> {
  const lm = api();
  let next: DeviceState;
  if (!lm) next = { kind: 'no-api' };
  else {
    try {
      const availability = await lm.availability(TEXT_ONLY);
      const current = store.get();
      next =
        availability === 'downloading'
          ? { kind: 'downloading', progress: current.kind === 'downloading' ? current.progress : 0 }
          : { kind: availability };
    } catch (error) {
      next = { kind: 'error', detail: error instanceof Error ? error.message : String(error) };
    }
  }
  store.set(next);
  return next;
}

let polling: ReturnType<typeof setInterval> | undefined;

/** Starts the model download. Chrome needs a user gesture, so call this from a click. */
export async function downloadDeviceModel(): Promise<void> {
  store.set({ kind: 'downloading', progress: 0 });
  try {
    await composeModel('prefer-on-device').initializeDeviceModel((loaded) => {
      store.set({ kind: 'downloading', progress: Math.max(0, Math.min(1, loaded)) });
    });
  } catch (error) {
    store.set({ kind: 'error', detail: error instanceof Error ? error.message : String(error) });
    return;
  }
  // Chrome finishes the download in the background; poll until it says the model is ready.
  clearInterval(polling);
  polling = setInterval(async () => {
    const state = await refreshDevice();
    if (state.kind !== 'downloading') clearInterval(polling);
  }, 1500);
}

export function useDevice(): DeviceState {
  return useStore(store);
}

export function deviceState(): DeviceState {
  return store.get();
}

export function deviceReady(state: DeviceState = store.get()): boolean {
  return state.kind === 'available';
}
