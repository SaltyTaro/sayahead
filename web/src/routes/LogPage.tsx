// What I said: the visit log (on this device only) and the on-device-only recap.
import { useEffect, useState } from 'react';
import { Cpu, LockKey, Trash, WarningCircle } from '@phosphor-icons/react';
import { deviceReady, useDevice } from '../ai/device';
import { makeRecap, type Recap } from '../ai/recap';
import { clearLog, loadLog, useLog, type LogEntry } from '../data/log';
import { useVisit } from '../data/visits';
import { clockTime, seconds } from '../lib/format';
import { resign } from '../lib/resign';
import { AiStatus, Inset, TopBar } from '../ui/parts';
import { SignBand } from '../ui/SignBand';
import { sayImmediate } from './immediate';
import { NotFound } from './NotFound';

function how(entry: LogEntry): string {
  const parts: string[] = [];
  switch (entry.how) {
    case 'immediate':
      parts.push('Stop or Wait, no AI');
      break;
    case 'tiles':
      parts.push('Tiles only, no AI');
      break;
    case 'typed':
      parts.push('Typed, no AI');
      break;
    case 'draft':
      parts.push(entry.source === 'on-device' ? 'Drafted on this device' : 'Drafted in the cloud');
      break;
  }
  if (entry.edited) parts.push('edited');
  if (entry.shown) parts.push('shown on screen');
  return parts.join(' · ');
}

export function LogPage({ visitId }: { visitId: string }) {
  const { loaded, visit } = useVisit(visitId);
  const entries = useLog(visitId);
  const device = useDevice();
  const [lastSaid, setLastSaid] = useState('');
  const [recap, setRecap] = useState<Recap | null>(null);
  const [state, setState] = useState<'idle' | 'working' | 'unavailable' | 'failed'>('idle');
  const [confirmClear, setConfirmClear] = useState(false);

  useEffect(() => {
    void loadLog(visitId);
  }, [visitId]);

  if (!loaded) return null;
  if (!visit) return <NotFound />;

  const immediate = (id: 'stop' | 'wait') => {
    const text = sayImmediate(visit.id, id);
    resign(() => setLastSaid(text));
  };

  const runRecap = async () => {
    if (!deviceReady(device)) {
      setState('unavailable');
      return;
    }
    setState('working');
    try {
      setRecap(await makeRecap(entries));
      setState('idle');
    } catch {
      setState('failed');
    }
  };

  const id = encodeURIComponent(visit.id);
  return (
    <>
      <TopBar back={{ to: `/visit/${id}/room`, label: 'Back to the room' }} title={visit.board.title}>
        <AiStatus />
      </TopBar>
      <SignBand onStop={() => immediate('stop')} onWait={() => immediate('wait')}>
        {lastSaid ? (
          <span className="band-sign-text">
            You said <b>“{lastSaid}”</b>
          </span>
        ) : (
          <span className="band-sign-hint">What you say stays on this device.</span>
        )}
      </SignBand>
      <main id="main" tabIndex={-1} className="page">
        <section className="intro">
          <h1>What I said</h1>
          <p className="lede">Everything you spoke or showed in this visit, kept only on this device.</p>
        </section>

        {entries.length === 0 ? (
          <p className="muted">Nothing yet. What you say in the room appears here.</p>
        ) : (
          <div role="table" aria-label="What I said">
            <div className="log-head" role="row">
              <span role="columnheader">Time</span>
              <span role="columnheader">What you said</span>
              <span role="columnheader">How</span>
            </div>
            <ol className="log">
              {entries.map((entry) => (
                <li className="log-row" key={entry.id} role="row">
                  <span className="log-time" role="cell">
                    {clockTime(entry.at)}
                  </span>
                  <span className="log-text" role="cell">
                    {entry.text}
                  </span>
                  <span className="log-how" role="cell">
                    {how(entry)}
                  </span>
                </li>
              ))}
            </ol>
          </div>
        )}

        <section className="section" aria-labelledby="recap-h">
          <h2 id="recap-h">
            <Inset icon={LockKey} size="sm" />
            Recap, made on this device only
          </h2>
          <p className="section-note">
            Gemini Nano sorts what you said into questions you asked, things you said no or not yet to, and things to
            follow up. This never uses the cloud.
          </p>
          <div className="actions">
            <button type="button" className="btn btn-ink" disabled={entries.length === 0 || state === 'working'} onClick={() => void runRecap()}>
              <Cpu weight="fill" aria-hidden="true" />
              {state === 'working' ? 'Making the recap…' : 'Make a recap'}
            </button>
            {entries.length > 0 &&
              (confirmClear ? (
                <button
                  type="button"
                  className="btn"
                  onBlur={() => setConfirmClear(false)}
                  onClick={() => {
                    void clearLog(visit.id);
                    setRecap(null);
                    setConfirmClear(false);
                  }}
                >
                  Tap again to clear the list
                </button>
              ) : (
                <button type="button" className="btn btn-quiet" onClick={() => setConfirmClear(true)}>
                  <Trash weight="bold" aria-hidden="true" />
                  Clear the list
                </button>
              ))}
          </div>
          {state === 'unavailable' && (
            <div className="notice" role="status">
              <Inset icon={WarningCircle} size="sm" />
              <p>
                A recap needs the on-device model, and this browser doesn’t have it ready. What you said is never sent to
                the cloud, so the list above is your record.
              </p>
            </div>
          )}
          {state === 'failed' && (
            <div className="notice notice-error" role="alert">
              <Inset icon={WarningCircle} size="sm" />
              <p>The recap didn’t work this time. The list above is complete.</p>
            </div>
          )}
          {recap && (
            <>
              <p className="muted tabular">Made on this device · Gemini Nano · {seconds(recap.millis)}</p>
              <div className="recap">
                <RecapColumn title="You asked" items={recap.asked} empty="No questions." />
                <RecapColumn title="You said no or not yet to" items={recap.declined} empty="Nothing declined." />
                <RecapColumn title="To follow up" items={recap.followUps} empty="Nothing to follow up." />
              </div>
            </>
          )}
        </section>
      </main>
    </>
  );
}

function RecapColumn({ title, items, empty }: { title: string; items: string[]; empty: string }) {
  return (
    <div className="recap-col">
      <h3>{title}</h3>
      {items.length ? (
        <ul>
          {items.map((item) => (
            <li key={item}>{item}</li>
          ))}
        </ul>
      ) : (
        <p className="muted">{empty}</p>
      )}
    </div>
  );
}
