import { flushSync } from 'react-dom';

/**
 * Applies a state change that re-signs the band, through a view transition when the browser has
 * one and the person hasn't asked for reduced motion. Only the band's sign animates (shell.css).
 */
export function resign(update: () => void) {
  const reduced = typeof matchMedia !== 'undefined' && matchMedia('(prefers-reduced-motion: reduce)').matches;
  if (typeof document === 'undefined' || typeof document.startViewTransition !== 'function' || reduced) {
    update();
    return;
  }
  document.startViewTransition(() => flushSync(update));
}
