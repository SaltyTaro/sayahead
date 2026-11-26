// Counts taps and time for one message: from the first tap (or keystroke) to Speak or Show.
import { useMemo, useRef } from 'react';

export interface Reading {
  taps: number;
  millis: number;
}

export interface TapMeter {
  tap(): void;
  read(): Reading;
  reset(): void;
}

export function useTapMeter(): TapMeter {
  const state = useRef<{ start: number | null; taps: number }>({ start: null, taps: 0 });
  return useMemo(
    () => ({
      tap() {
        const s = state.current;
        if (s.start === null) s.start = performance.now();
        s.taps += 1;
      },
      read() {
        const s = state.current;
        return { taps: s.taps, millis: s.start === null ? 0 : Math.round(performance.now() - s.start) };
      },
      reset() {
        state.current = { start: null, taps: 0 };
      },
    }),
    [],
  );
}
