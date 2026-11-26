// The sign band: Stop and Wait are always one tap away and use no model. The middle of the band
// re-signs at each decision point (staff said, drafting, you said).
import type { ReactNode } from 'react';
import { HandPalm, Keyboard, Pause } from '@phosphor-icons/react';
import { Inset } from './parts';

export function SignBand({
  onStop,
  onWait,
  onType,
  saying = false,
  children,
}: {
  saying?: boolean;
  onStop: () => void;
  onWait: () => void;
  onType?: () => void;
  children?: ReactNode;
}) {
  return (
    <section className={saying ? 'band band-saying' : 'band'} aria-label="Stop, Wait and what is happening now">
      <button type="button" className="band-act" onClick={onStop}>
        <Inset icon={HandPalm} size="lg" />
        Stop
        <span className="sr-only">: says “Please stop.” now</span>
      </button>
      <span className="band-rule" aria-hidden="true" />
      <button type="button" className="band-act" onClick={onWait}>
        <Inset icon={Pause} size="lg" />
        Wait
        <span className="sr-only">: says “Please wait. I’m typing.” now</span>
      </button>
      <div className="band-sign" aria-live={saying ? 'off' : 'polite'}>
        {children}
      </div>
      {onType && (
        <button type="button" className="btn band-type" onClick={onType} aria-label="Type my own words">
          <Keyboard weight="bold" aria-hidden="true" />
          <span className="band-type-label">Type my own words</span>
        </button>
      )}
    </section>
  );
}
