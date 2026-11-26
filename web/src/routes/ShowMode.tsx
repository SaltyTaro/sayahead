// Show mode: large text for the person across the room, fullscreen, screen kept awake, flippable.
import { useEffect, useLayoutEffect, useRef, useState, type KeyboardEvent } from 'react';
import { createPortal } from 'react-dom';
import { ArrowsDownUp, X } from '@phosphor-icons/react';

function fit(stage: HTMLElement, text: HTMLElement) {
  const style = getComputedStyle(stage);
  const maxW = stage.clientWidth - parseFloat(style.paddingLeft) - parseFloat(style.paddingRight);
  const maxH = stage.clientHeight - parseFloat(style.paddingTop) - parseFloat(style.paddingBottom);
  let lo = 20;
  let hi = 480;
  while (hi - lo > 1) {
    const mid = Math.floor((lo + hi) / 2);
    text.style.fontSize = `${mid}px`;
    if (text.scrollWidth <= maxW && text.scrollHeight <= maxH) lo = mid;
    else hi = mid;
  }
  text.style.fontSize = `${lo}px`;
}

export function ShowMode({ text, onDone }: { text: string; onDone: () => void }) {
  const [flipped, setFlipped] = useState(false);
  const stage = useRef<HTMLDivElement>(null);
  const words = useRef<HTMLParagraphElement>(null);
  const done = useRef<HTMLButtonElement>(null);
  const flip = useRef<HTMLButtonElement>(null);

  useLayoutEffect(() => {
    const s = stage.current;
    const w = words.current;
    if (!s || !w) return;
    fit(s, w);
    const observer = new ResizeObserver(() => fit(s, w));
    observer.observe(s);
    return () => observer.disconnect();
  }, [text]);

  useEffect(() => {
    const root = document.getElementById('root');
    root?.setAttribute('inert', '');
    done.current?.focus();
    let lock: WakeLockSentinel | undefined;
    navigator.wakeLock?.request('screen').then((l) => (lock = l)).catch(() => undefined);
    return () => {
      root?.removeAttribute('inert');
      void lock?.release().catch(() => undefined);
      if (document.fullscreenElement) void document.exitFullscreen().catch(() => undefined);
    };
  }, []);

  const onKeyDown = (event: KeyboardEvent<HTMLDivElement>) => {
    if (event.key === 'Escape') {
      event.preventDefault();
      onDone();
    } else if (event.key === 'Tab') {
      // Keep focus on the two controls.
      event.preventDefault();
      (document.activeElement === done.current ? flip.current : done.current)?.focus();
    }
  };

  return createPortal(
    <div className="show on-dark" role="dialog" aria-modal="true" aria-label="Your words, shown on screen" onKeyDown={onKeyDown}>
      <div className="show-stage" ref={stage}>
        <p className="show-text" ref={words} data-flipped={flipped}>
          {text}
        </p>
      </div>
      <div className="show-bar">
        <button type="button" className="btn" ref={flip} aria-pressed={flipped} onClick={() => setFlipped((f) => !f)}>
          <ArrowsDownUp weight="bold" aria-hidden="true" />
          Flip
        </button>
        <button type="button" className="btn" ref={done} onClick={onDone}>
          <X weight="bold" aria-hidden="true" />
          Done
        </button>
      </div>
    </div>,
    document.body,
  );
}
