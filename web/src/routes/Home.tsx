// Home: your visits, the AI on this device, how SayAhead uses AI, and opening a shared code.
import { useState, type FormEvent } from 'react';
import { Cloud, Cpu, DeviceMobile, HandPalm, LockKey, Signpost, SpeakerHigh, Wrench } from '@phosphor-icons/react';
import { deleteVisit, saveVisit, SAMPLE_ID, useVisits, type Visit } from '../data/visits';
import { newId, plural, shortDate } from '../lib/format';
import { totals } from '../bench/benchmark';
import { Link, navigate } from '../router';
import { fetchSharedBoard, isValidCode, normalizeCode, ShareError, CODE_LENGTH } from '../share/share';
import { useOnline } from '../net';
import { DevicePanel } from '../ui/DevicePanel';
import { VoicePanel } from '../ui/VoicePanel';
import { AiStatus, Inset, TopBar } from '../ui/parts';

function origin(visit: Visit): string {
  switch (visit.origin) {
    case 'sample':
      return 'Sample visit · fictional dental clinic handout';
    case 'pdf':
      return `Built from ${visit.pdfName ?? 'a PDF'} on ${shortDate(visit.createdAt)}`;
    case 'code':
      return `Opened from a code on ${shortDate(visit.createdAt)}`;
  }
}

export function Home() {
  const { loaded, visits } = useVisits();
  return (
    <>
      <TopBar>
        <AiStatus />
        <Link className="btn btn-frame" to="/diagnostics" aria-label="Diagnostics">
          <Wrench weight="bold" aria-hidden="true" />
          <span className="narrow-hide">Diagnostics</span>
        </Link>
      </TopBar>
      <main id="main" tabIndex={-1} className="page">
        <section className="intro">
          <h1>Say your own thing when the visit goes off script.</h1>
          <p className="lede">
            For adults who speak through text-to-speech. The night before, SayAhead turns the clinic’s handout into a
            small board of words and questions. In the room it works offline: tap a few tiles, check the sentence it
            drafts, and speak it.
          </p>
          <div className="actions">
            <Link className="btn btn-sign btn-lg" to={`/visit/${SAMPLE_ID}/room`}>
              Try the sample visit
            </Link>
            <Link className="btn btn-ink btn-lg" to="/prepare">
              Prepare a new visit
            </Link>
          </div>
        </section>

        <section className="section" aria-labelledby="visits-h">
          <h2 id="visits-h">
            <Inset icon={Signpost} size="sm" />
            Your visits
          </h2>
          {loaded && (
            <ul className="visits">
              {visits.map((visit) => (
                <VisitRow key={visit.id} visit={visit} />
              ))}
            </ul>
          )}
        </section>

        <section className="section" aria-labelledby="device-h">
          <h2 id="device-h">
            <Inset icon={Cpu} size="sm" />
            AI on this device
          </h2>
          <DevicePanel />
        </section>

        <section className="section" aria-labelledby="voice-h">
          <h2 id="voice-h">
            <Inset icon={SpeakerHigh} size="sm" />
            Your voice
          </h2>
          <VoicePanel />
        </section>

        <section className="section" aria-labelledby="how-h">
          <h2 id="how-h">
            <Inset icon={Cloud} size="sm" />
            How SayAhead uses AI
          </h2>
          <div className="how" role="table" aria-label="Where each feature runs">
            <div className="how-row" role="row">
              <Inset icon={Cloud} />
              <b role="cell">Board from the clinic’s PDF</b>
              <span className="mode" role="cell">
                Cloud only
              </span>
              <span role="cell">Runs before the visit, with internet. On-device models can’t read PDFs.</span>
            </div>
            <div className="how-row" role="row">
              <Inset icon={Cpu} />
              <b role="cell">Sentences from your tiles</b>
              <span className="mode" role="cell">
                On this device first
              </span>
              <span role="cell">Works offline in the room and keeps what you say private. Uses the cloud only when this browser has no on-device model.</span>
            </div>
            <div className="how-row" role="row">
              <Inset icon={LockKey} />
              <b role="cell">Recap of what you said</b>
              <span className="mode" role="cell">
                On this device only
              </span>
              <span role="cell">Never leaves this device. Without an on-device model you get the plain list instead.</span>
            </div>
            <div className="how-row" role="row">
              <Inset icon={HandPalm} />
              <b role="cell">Stop, Wait, Speak as is</b>
              <span className="mode" role="cell">
                No AI
              </span>
              <span role="cell">Communication never waits on AI.</span>
            </div>
          </div>
          <p className="section-note">
            Every draft is checked against the tiles you tapped. A draft that drops one, turns a “not yet” into a
            “yes”, or adds a question you didn’t ask is hidden, and the tiles-only sentence is always there.
          </p>
          <p className="section-note">
            Measured on 12 clinic messages: <b className="tabular">{totals.taps} taps</b> with SayAhead against{' '}
            <b className="tabular">{totals.keys} keystrokes</b> to type them. <Link to="/benchmark">Open the benchmark</Link>{' '}
            to time your own runs.
          </p>
        </section>

        <section className="section" aria-labelledby="code-h">
          <h2 id="code-h">
            <Inset icon={DeviceMobile} size="sm" />
            Open a board from another device
          </h2>
          <CodeForm />
        </section>
      </main>
    </>
  );
}

function VisitRow({ visit }: { visit: Visit }) {
  const [confirming, setConfirming] = useState(false);
  const id = encodeURIComponent(visit.id);
  return (
    <li className="visit-row">
      <div>
        <h3>{visit.title.replace(/-/g, '‑')}</h3>
        <p className="visit-meta">
          {origin(visit)} · {plural(visit.board.topics.length, 'topic')}
        </p>
      </div>
      <div className="visit-actions">
        <Link className="btn btn-ink" to={`/visit/${id}/room`}>
          Open in the room
        </Link>
        <Link className="btn" to={`/visit/${id}/review`}>
          Review board
        </Link>
        {confirming ? (
          <button type="button" className="btn" onClick={() => void deleteVisit(visit.id)} onBlur={() => setConfirming(false)}>
            {visit.id === SAMPLE_ID ? 'Tap again to reset' : 'Tap again to delete'}
          </button>
        ) : (
          <button type="button" className="btn btn-quiet" onClick={() => setConfirming(true)}>
            {visit.id === SAMPLE_ID ? 'Reset' : 'Delete'}
          </button>
        )}
      </div>
    </li>
  );
}

function CodeForm() {
  const [code, setCode] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const online = useOnline();

  const submit = async (event: FormEvent) => {
    event.preventDefault();
    const normalized = normalizeCode(code);
    if (!isValidCode(normalized)) {
      setError(`A code has ${CODE_LENGTH} letters and numbers, like K7P 3QX.`);
      return;
    }
    setBusy(true);
    setError('');
    try {
      const board = await fetchSharedBoard(normalized);
      const now = Date.now();
      const visit: Visit = { id: newId(), title: board.title, board, origin: 'code', createdAt: now, updatedAt: now };
      await saveVisit(visit);
      navigate(`/visit/${visit.id}/room`);
    } catch (e) {
      setError(e instanceof ShareError ? e.message : 'The board couldn’t be opened. Try again in a moment.');
    } finally {
      setBusy(false);
    }
  };

  return (
    <form className="code-form" onSubmit={(e) => void submit(e)} noValidate>
      <div className="field">
        <label className="field-label" htmlFor="code">
          Code from “Send to my phone”
        </label>
        <input
          id="code"
          className="input code-input"
          value={code}
          onChange={(e) => setCode(e.target.value)}
          autoComplete="off"
          autoCapitalize="characters"
          spellCheck={false}
          maxLength={9}
          aria-invalid={Boolean(error)}
          aria-describedby={error ? 'code-error' : undefined}
        />
      </div>
      <button type="submit" className="btn btn-ink" disabled={busy || !online}>
        {busy ? 'Opening…' : 'Open board'}
      </button>
      {!online && <p className="muted">Opening a code needs the internet.</p>}
      {error && (
        <p id="code-error" className="notice notice-error" role="alert">
          {error}
        </p>
      )}
    </form>
  );
}
