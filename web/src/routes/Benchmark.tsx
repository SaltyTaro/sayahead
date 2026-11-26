// The benchmark: 12 clinic messages from shared/eval/benchmark.json.
// 1. Fewest taps with SayAhead against keystrokes to type the same sentence (counted, no model).
// 2. Timed runs by the person: each message in the real room, and typed. Kept on this device.
// 3. The composer run: the 12 messages through the composer and meaning check, per inference mode.
import { Fragment, useEffect, useRef, useState, type ReactNode } from 'react';
import { DownloadSimple, Keyboard, Play, SpeakerHigh, Trash } from '@phosphor-icons/react';
import { compose, passingDrafts, type ComposeOutcome } from '../ai/composer';
import { useDevice } from '../ai/device';
import { plainReason } from '../ai/errors';
import type { Route } from '../ai/models';
import { benchmark, chosenFor, fewestTaps, messageNumber, tileLabel, totals, typingKeys, type BenchMessage } from '../bench/benchmark';
import { addTrial, clearTrials, loadTrials, trialFor, useTrials, type Trial } from '../bench/trials';
import { plural, seconds } from '../lib/format';
import { median } from '../lib/stats';
import { useOnline } from '../net';
import { Link } from '../router';
import { speak } from '../speech';
import { AiStatus, TopBar } from '../ui/parts';

const ROUTES: { route: Route; label: string }[] = [
  { route: 'prefer-on-device', label: 'Prefer on-device' },
  { route: 'only-on-device', label: 'On-device only' },
  { route: 'only-in-cloud', label: 'Cloud only' },
];

interface RunRow {
  route: Route;
  messageId: string;
  outcome: ComposeOutcome;
}

const messages = benchmark.messages;

function trialHow(trial: Trial): string {
  if (trial.mode === 'typing') return 'typed';
  if (trial.how === 'draft') return trial.source === 'on-device' ? 'draft made on this device' : 'draft made in the cloud';
  if (trial.how === 'tiles') return 'tiles only, no AI';
  return 'typed in the room';
}

export function Benchmark() {
  const trials = useTrials();
  const device = useDevice();
  const online = useOnline();
  const [typing, setTyping] = useState<string | null>(null);
  const [runs, setRuns] = useState<RunRow[]>([]);
  const [busy, setBusy] = useState<Route | null>(null);
  const [progress, setProgress] = useState('');
  const [announcement, setAnnouncement] = useState('');
  const [confirmClear, setConfirmClear] = useState(false);

  useEffect(() => {
    void loadTrials();
  }, []);

  const closeTyping = (id: string, said?: string) => {
    setTyping(null);
    if (said) setAnnouncement(said);
    requestAnimationFrame(() => document.getElementById(`type-${id}`)?.focus());
  };

  const runComposer = async (route: Route) => {
    setBusy(route);
    setAnnouncement('');
    const rows: RunRow[] = [];
    for (const [i, m] of messages.entries()) {
      setProgress(`${ROUTES.find((r) => r.route === route)?.label}: message ${i + 1} of ${messages.length}…`);
      const outcome = await compose({ visitTitle: benchmark.visitTitle, heard: m.staffSaid, chosen: chosenFor(m), typed: '' }, route);
      rows.push({ route, messageId: m.id, outcome });
    }
    setRuns((prev) => [...prev.filter((r) => r.route !== route), ...rows]);
    setProgress('');
    setBusy(null);
    const faithful = rows.filter((r) => passingDrafts(r.outcome).length > 0).length;
    setAnnouncement(`Composer run finished: ${faithful} of ${rows.length} messages got a faithful draft.`);
  };

  const download = () => {
    const report = {
      createdAt: new Date().toISOString(),
      userAgent: navigator.userAgent,
      onDeviceModel: device.kind,
      online,
      fewestTaps: messages.map((m) => ({ id: m.id, want: m.want, tiles: m.tiles, sayahead: fewestTaps(m), typing: typingKeys(m) })),
      timedRuns: trials,
      composerRuns: runs.map((r) => ({
        route: r.route,
        messageId: r.messageId,
        source: r.outcome.source,
        model: r.outcome.model,
        millis: r.outcome.millis,
        fallback: r.outcome.fallback ?? null,
        secondTry: Boolean(r.outcome.firstAttempt),
        faithful: passingDrafts(r.outcome).map((d) => d.text),
        error: r.outcome.error ?? null,
      })),
    };
    const url = URL.createObjectURL(new Blob([JSON.stringify(report, null, 2)], { type: 'application/json' }));
    const a = document.createElement('a');
    a.href = url;
    a.download = `sayahead-benchmark-${Date.now()}.json`;
    a.click();
    URL.revokeObjectURL(url);
  };

  // Messages timed both ways, compared like for like.
  const paired = messages
    .map((m) => ({ m, s: trialFor(trials, m.id, 'sayahead'), t: trialFor(trials, m.id, 'typing') }))
    .filter((p): p is { m: BenchMessage; s: Trial; t: Trial } => Boolean(p.s && p.t));
  const sayRuns = messages.map((m) => trialFor(trials, m.id, 'sayahead')).filter((t): t is Trial => Boolean(t));
  const typeRuns = messages.map((m) => trialFor(trials, m.id, 'typing')).filter((t): t is Trial => Boolean(t));

  const summaries = ROUTES.map(({ route, label }) => {
    const rows = runs.filter((r) => r.route === route);
    const answered = rows.filter((r) => r.outcome.source !== 'error');
    return {
      route,
      label,
      count: rows.length,
      onDevice: rows.filter((r) => r.outcome.source === 'on-device').length,
      faithful: rows.filter((r) => passingDrafts(r.outcome).length > 0).length,
      secondTry: rows.filter((r) => r.outcome.firstAttempt).length,
      median: median(answered.map((r) => r.outcome.millis)),
      rows,
    };
  }).filter((s) => s.count > 0);

  return (
    <>
      <TopBar back={{ to: '/', label: 'Visits' }} title="Benchmark">
        <AiStatus />
      </TopBar>
      <p className="sr-only" aria-live="polite">
        {announcement}
      </p>
      <main id="main" tabIndex={-1} className="page">
        <section className="intro">
          <h1>12 clinic messages, measured</h1>
          <p className="lede">
            How many taps SayAhead takes to get a message across at the sample dental visit, against typing the same
            sentence into a speech app. Timed runs stay on this device.
          </p>
        </section>

        <section className="section" aria-labelledby="fewest-h">
          <h2 id="fewest-h">Fewest taps</h2>
          <p className="section-note">
            SayAhead: the tiles, then Draft, pick a draft and Speak. Typing: every character, then Speak, with no word
            prediction. Across the 12 messages that is <b className="tabular">{totals.taps} taps</b> against{' '}
            <b className="tabular">{totals.keys} keystrokes</b>, {totals.percentFewer}% fewer.
          </p>
          <table className="bench-board">
            <caption className="sr-only">Fewest taps with SayAhead against keystrokes to type the same message</caption>
            <thead>
              <tr>
                <th scope="col" className="bench-n">
                  <span aria-hidden="true">#</span>
                  <span className="sr-only">Message number</span>
                </th>
                <th scope="col">Message</th>
                <th scope="col" className="narrow-hide">
                  Tiles
                </th>
                <th scope="col" className="bench-count bench-count-sign">
                  SayAhead
                </th>
                <th scope="col" className="bench-count">
                  Typing
                </th>
              </tr>
            </thead>
            <tbody>
              {messages.map((m) => (
                <tr key={m.id}>
                  <td className="bench-n">{messageNumber(m)}</td>
                  <td>
                    <span className="bench-want">{m.want}</span>
                    <span className="bench-staff">Staff said “{m.staffSaid}”</span>
                  </td>
                  <td className="bench-tiles narrow-hide">{m.tiles.map(tileLabel).join(' · ')}</td>
                  <td className="bench-count bench-count-sign">{fewestTaps(m)}</td>
                  <td className="bench-count">{typingKeys(m)}</td>
                </tr>
              ))}
            </tbody>
            <tfoot>
              <tr>
                <th scope="row" colSpan={2} className="bench-total-label">
                  All 12 messages
                </th>
                <td className="narrow-hide" />
                <td className="bench-count bench-count-sign">{totals.taps}</td>
                <td className="bench-count">{totals.keys}</td>
              </tr>
            </tfoot>
          </table>
        </section>

        <section className="section" aria-labelledby="timed-h">
          <h2 id="timed-h">Time yourself</h2>
          <p className="section-note">
            Run each message in the real room, then type the same sentence. The clock starts at your first tap or
            keystroke and stops when you speak. Copying a sentence you can see is as fast as typing gets, so this
            favours typing.
          </p>
          {paired.length > 0 && (
            <p className="bench-result">
              On the {plural(paired.length, 'message')} you ran both ways, SayAhead took a median of{' '}
              <b className="tabular">{seconds(median(paired.map((p) => p.s.millis)))}</b> and{' '}
              <b className="tabular">{median(paired.map((p) => p.s.taps))} taps</b>. Typing took{' '}
              <b className="tabular">{seconds(median(paired.map((p) => p.t.millis)))}</b> and{' '}
              <b className="tabular">{median(paired.map((p) => p.t.taps))} keystrokes</b>.
            </p>
          )}
          <div className="table-scroll" role="region" aria-label="Your timed runs (scrolls sideways on small screens)" tabIndex={0}>
            <table className="log bench-runs">
              <caption className="sr-only">Your timed runs, one row per message</caption>
              <thead>
                <tr>
                  <th scope="col" className="bench-n">
                    <span aria-hidden="true">#</span>
                    <span className="sr-only">Message number</span>
                  </th>
                  <th scope="col" className="narrow-hide">
                    Message
                  </th>
                  <th scope="col">In SayAhead</th>
                  <th scope="col">Typed</th>
                </tr>
              </thead>
              <tbody>
                {messages.map((m) => {
                  const n = messageNumber(m);
                  const s = trialFor(trials, m.id, 'sayahead');
                  const t = trialFor(trials, m.id, 'typing');
                  return (
                    <Fragment key={m.id}>
                      <tr>
                        <td className="log-time">{n}</td>
                        <td className="bench-run-want narrow-hide">{m.want}</td>
                        <td>
                          <RunCell trial={s} unit="tap">
                            <Link className="btn" to={`/benchmark/${m.id}`}>
                              <Play weight="fill" aria-hidden="true" />
                              {s ? 'Run again' : 'Run'}
                              {!s && <span className="narrow-hide"> in the room</span>}
                              <span className="sr-only">: message {n}</span>
                            </Link>
                          </RunCell>
                        </td>
                        <td>
                          <RunCell trial={t} unit="keystroke">
                            <button
                              id={`type-${m.id}`}
                              type="button"
                              className="btn"
                              aria-expanded={typing === m.id}
                              onClick={() => setTyping(typing === m.id ? null : m.id)}
                            >
                              <Keyboard weight="bold" aria-hidden="true" />
                              {t ? 'Type again' : 'Type it'}
                              <span className="sr-only">: message {n}</span>
                            </button>
                          </RunCell>
                        </td>
                      </tr>
                      {typing === m.id && (
                        <tr className="bench-type-row">
                          <td colSpan={4}>
                            <TypingTrial message={m} onClose={(said) => closeTyping(m.id, said)} />
                          </td>
                        </tr>
                      )}
                    </Fragment>
                  );
                })}
              </tbody>
              {(sayRuns.length > 0 || typeRuns.length > 0) && (
                <tfoot>
                  <tr>
                    <th scope="row" colSpan={2}>
                      Median of your runs
                    </th>
                    <td className="tabular">
                      {sayRuns.length ? `${median(sayRuns.map((r) => r.taps))} taps · ${seconds(median(sayRuns.map((r) => r.millis)))}` : '—'}
                    </td>
                    <td className="tabular">
                      {typeRuns.length ? `${median(typeRuns.map((r) => r.taps))} keys · ${seconds(median(typeRuns.map((r) => r.millis)))}` : '—'}
                    </td>
                  </tr>
                </tfoot>
              )}
            </table>
          </div>
          {trials.length > 0 && (
            <div className="actions">
              {confirmClear ? (
                <button
                  type="button"
                  className="btn"
                  onBlur={() => setConfirmClear(false)}
                  onClick={() => {
                    void clearTrials();
                    setConfirmClear(false);
                    setAnnouncement('Timed runs cleared.');
                  }}
                >
                  Tap again to clear your runs
                </button>
              ) : (
                <button type="button" className="btn btn-quiet" onClick={() => setConfirmClear(true)}>
                  <Trash weight="bold" aria-hidden="true" />
                  Clear your runs
                </button>
              )}
            </div>
          )}
        </section>

        <section className="section" aria-labelledby="composer-h">
          <h2 id="composer-h">The composer on all 12</h2>
          <p className="section-note">
            Sends each message’s tiles, with what staff said, through the composer and the meaning check, as the room
            does. A draft counts only if it keeps every tile. Run it on-device, then again with the network off.
          </p>
          <div className="actions">
            {ROUTES.map(({ route, label }) => (
              <button key={route} type="button" className="btn" disabled={busy !== null} onClick={() => void runComposer(route)}>
                {busy === route ? 'Running…' : `Run: ${label.toLowerCase()}`}
              </button>
            ))}
          </div>
          {progress && (
            <p role="status" className="tabular">
              {progress}
            </p>
          )}
          {summaries.length > 0 && (
            <table className="diag-table">
              <caption className="sr-only">Composer runs by inference mode</caption>
              <thead>
                <tr>
                  <th scope="col">Mode</th>
                  <th scope="col">Ran on this device</th>
                  <th scope="col">With a faithful draft</th>
                  <th scope="col">Needed a second try</th>
                  <th scope="col">Median time</th>
                </tr>
              </thead>
              <tbody>
                {summaries.map((s) => (
                  <tr key={s.route}>
                    <th scope="row">{s.label}</th>
                    <td>
                      {s.onDevice} of {s.count}
                    </td>
                    <td>
                      {s.faithful} of {s.count}
                    </td>
                    <td>{s.secondTry}</td>
                    <td>{seconds(s.median)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
          {summaries.map((s) => (
            <details key={s.route} className="bench-details">
              <summary>Every draft: {s.label.toLowerCase()}</summary>
              <table className="diag-table">
                <caption className="sr-only">First faithful draft for each message, {s.label.toLowerCase()}</caption>
                <thead>
                  <tr>
                    <th scope="col">#</th>
                    <th scope="col">Ran</th>
                    <th scope="col">Took</th>
                    <th scope="col">First faithful draft</th>
                  </tr>
                </thead>
                <tbody>
                  {s.rows.map((r) => {
                    const m = messages.find((x) => x.id === r.messageId)!;
                    const best = passingDrafts(r.outcome)[0]?.text;
                    return (
                      <tr key={r.messageId}>
                        <td>{messageNumber(m)}</td>
                        <td>
                          {r.outcome.source === 'error' ? 'did not run' : r.outcome.source}
                          {r.outcome.fallback ? ' (fallback)' : ''}
                        </td>
                        <td>{seconds(r.outcome.millis)}</td>
                        <td>
                          {r.outcome.source === 'error'
                            ? plainReason(r.outcome.error)
                            : (best ?? 'None kept every tile; the tiles-only sentence is offered.')}
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </details>
          ))}
        </section>

        <section className="section" aria-labelledby="report-h">
          <h2 id="report-h">Report</h2>
          <p className="section-note">
            A JSON file with the counts, your timed runs and the composer runs, plus this browser and its on-device model
            status.
          </p>
          <div className="actions">
            <button type="button" className="btn btn-ink" onClick={download}>
              <DownloadSimple weight="bold" aria-hidden="true" />
              Download the report
            </button>
          </div>
        </section>
      </main>
    </>
  );
}

function RunCell({ trial, unit, children }: { trial?: Trial; unit: 'tap' | 'keystroke'; children: ReactNode }) {
  return (
    <div className="bench-run">
      {trial ? (
        <p className="bench-run-result">
          <b className="tabular">
            {plural(trial.taps, unit)} · {seconds(trial.millis)}
          </b>
          <span className="bench-run-how">{trialHow(trial)}</span>
        </p>
      ) : (
        <p className="bench-run-result muted">Not run yet</p>
      )}
      {children}
    </div>
  );
}

function TypingTrial({ message, onClose }: { message: BenchMessage; onClose: (said?: string) => void }) {
  const [text, setText] = useState('');
  const [keys, setKeys] = useState(0);
  const [now, setNow] = useState(0);
  const start = useRef<number | null>(null);
  const keyCount = useRef(0);

  useEffect(() => {
    const id = window.setInterval(() => setNow(performance.now()), 100);
    return () => window.clearInterval(id);
  }, []);

  const elapsed = start.current === null ? 0 : Math.max(0, now - start.current);
  const n = messageNumber(message);

  const finish = () => {
    const spoken = text.trim();
    if (!spoken || start.current === null) return;
    const millis = Math.round(performance.now() - start.current);
    const taps = keyCount.current + 1; // the keystrokes, then Speak
    void speak(spoken);
    void addTrial({ messageId: message.id, mode: 'typing', taps, millis, text: spoken });
    onClose(`Recorded message ${n} typed: ${plural(taps, 'keystroke')} in ${seconds(millis)}.`);
  };

  return (
    <div className="bench-type">
      <p className="bench-type-task">
        Staff said “{message.staffSaid}” Type: <b>“{message.want}”</b>
      </p>
      <label className="field-label" htmlFor={`typed-${message.id}`}>
        Type message {n}, then press Enter or Speak. Pasting is off.
      </label>
      <textarea
        id={`typed-${message.id}`}
        className="textarea bench-typed"
        rows={2}
        autoFocus
        value={text}
        onChange={(e) => {
          if (start.current === null) start.current = performance.now();
          keyCount.current += 1;
          setKeys(keyCount.current);
          setText(e.target.value);
        }}
        onPaste={(e) => e.preventDefault()}
        onKeyDown={(e) => {
          if (e.key === 'Enter' && !e.shiftKey) {
            e.preventDefault();
            finish();
          }
          if (e.key === 'Escape') onClose();
        }}
      />
      <div className="bench-type-foot">
        <p className="bench-clock tabular" aria-hidden="true">
          {plural(keys, 'keystroke')} · {seconds(elapsed)}
        </p>
        <div className="actions">
          <button type="button" className="btn btn-ink" disabled={!text.trim()} onClick={finish}>
            <SpeakerHigh weight="fill" aria-hidden="true" />
            Speak
          </button>
          <button type="button" className="btn btn-quiet" onClick={() => onClose()}>
            Cancel
          </button>
        </div>
      </div>
    </div>
  );
}
