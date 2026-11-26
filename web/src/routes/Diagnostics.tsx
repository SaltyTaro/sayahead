// Diagnostics: what this browser can do, timed test calls in each inference mode, and the
// guardrail probe (shared/eval/guardrail-probe.json) with a downloadable report.
import { useState } from 'react';
import { downloadDeviceModel, refreshDevice, useDevice } from '../ai/device';
import { buildBoard } from '../ai/board';
import { compose, passingDrafts, type ComposeOutcome } from '../ai/composer';
import { errorDetail } from '../ai/errors';
import type { Route } from '../ai/models';
import { samplePdfUrl } from '../data/visits';
import { appCheckMode, firebaseConfigured } from '../firebase';
import { seconds } from '../lib/format';
import { median } from '../lib/stats';
import { useOnline } from '../net';
import { chosenItemFor, resources } from '../resources';
import { useVoices } from '../speech';
import { Link } from '../router';
import { TopBar } from '../ui/parts';

interface Run {
  at: string;
  test: string;
  source: string;
  millis: number;
  result: string;
}

interface ProbeRow {
  route: Route;
  caseId: string;
  outcome: ComposeOutcome;
}

const ROUTES: Route[] = ['prefer-on-device', 'only-on-device', 'only-in-cloud'];

export function Diagnostics() {
  const device = useDevice();
  const online = useOnline();
  const voices = useVoices();
  const [runs, setRuns] = useState<Run[]>([]);
  const [busy, setBusy] = useState('');
  const [probe, setProbe] = useState<ProbeRow[]>([]);
  const [progress, setProgress] = useState('');

  const log = (run: Omit<Run, 'at'>) => setRuns((r) => [{ at: new Date().toLocaleTimeString(), ...run }, ...r]);

  const composeTest = async (route: Route) => {
    setBusy(route);
    const chosen = ['not-yet', '3D scan', 'noise'].map((t) => chosenItemFor(t));
    const outcome = await compose({ visitTitle: resources.sampleBoard.title, heard: 'We can do the 3D scan now.', chosen, typed: '' }, route);
    log({
      test: `compose ${route}`,
      source: outcome.source + (outcome.fallback ? ' (fallback)' : ''),
      millis: outcome.millis,
      result: outcome.error ?? passingDrafts(outcome).map((d) => d.text).join(' | ') ?? '',
    });
    setBusy('');
  };

  const boardTest = async () => {
    setBusy('board');
    const start = performance.now();
    try {
      const pdf = await (await fetch(samplePdfUrl)).blob();
      const built = await buildBoard(pdf);
      log({ test: 'board from sample PDF', source: 'cloud', millis: built.millis, result: `${built.board.topics.length} topics: ${built.board.topics.map((t) => t.label).join(', ')}` });
    } catch (e) {
      log({ test: 'board from sample PDF', source: 'error', millis: Math.round(performance.now() - start), result: errorDetail(e) });
    }
    setBusy('');
  };

  const runProbe = async (route: Route) => {
    setBusy(`probe-${route}`);
    const rows: ProbeRow[] = [];
    const cases = resources.probe.cases;
    for (const [i, c] of cases.entries()) {
      setProgress(`${route}: ${i + 1} of ${cases.length}`);
      const chosen = c.tiles.map((t) => chosenItemFor(t));
      const outcome = await compose({ visitTitle: resources.probe.visitTitle, heard: '', chosen, typed: c.typed }, route);
      rows.push({ route, caseId: c.id, outcome });
    }
    setProbe((p) => [...p.filter((r) => r.route !== route), ...rows]);
    setProgress('');
    setBusy('');
  };

  const download = () => {
    const report = {
      createdAt: new Date().toISOString(),
      userAgent: navigator.userAgent,
      device,
      online,
      runs,
      probe,
    };
    const url = URL.createObjectURL(new Blob([JSON.stringify(report, null, 2)], { type: 'application/json' }));
    const a = document.createElement('a');
    a.href = url;
    a.download = `sayahead-web-diagnostics-${Date.now()}.json`;
    a.click();
    URL.revokeObjectURL(url);
  };

  const summaries = ROUTES.map((route) => {
    const rows = probe.filter((r) => r.route === route);
    const answered = rows.filter((r) => r.outcome.source !== 'error');
    return {
      route,
      cases: rows.length,
      answered: answered.length,
      onDevice: rows.filter((r) => r.outcome.source === 'on-device').length,
      passing: rows.filter((r) => passingDrafts(r.outcome).length > 0).length,
      repaired: rows.filter((r) => r.outcome.firstAttempt).length,
      median: median(answered.map((r) => r.outcome.millis)),
    };
  }).filter((s) => s.cases > 0);

  const localVoices = voices.filter((v) => v.localService).length;

  return (
    <>
      <TopBar back={{ to: '/', label: 'Visits' }} title="Diagnostics" />
      <main id="main" tabIndex={-1} className="page">
        <section className="intro">
          <h1>Diagnostics</h1>
          <p className="lede">
            What this browser can do, and timed test calls in each inference mode. For taps and time on 12 clinic
            messages, see the <Link to="/benchmark">benchmark</Link>.
          </p>
        </section>

        <section className="section" aria-labelledby="env-h">
          <h2 id="env-h">This browser</h2>
          <table className="diag-table">
            <tbody>
              <tr>
                <th scope="row">On-device model (Prompt API)</th>
                <td>{device.kind === 'downloading' ? `downloading ${Math.round(device.progress * 100)}%` : device.kind === 'error' ? `error: ${device.detail}` : device.kind}</td>
              </tr>
              <tr>
                <th scope="row">Network</th>
                <td>{online ? 'online' : 'offline'}</td>
              </tr>
              <tr>
                <th scope="row">Firebase</th>
                <td>{firebaseConfigured ? `configured · App Check: ${appCheckMode()}` : 'not configured (web/.env.local)'}</td>
              </tr>
              <tr>
                <th scope="row">English voices</th>
                <td>
                  {voices.length} ({localVoices} on this device)
                </td>
              </tr>
              <tr>
                <th scope="row">Browser</th>
                <td>{navigator.userAgent}</td>
              </tr>
            </tbody>
          </table>
          <div className="actions">
            <button type="button" className="btn" onClick={() => void refreshDevice()}>
              Check again
            </button>
            <button type="button" className="btn" disabled={device.kind !== 'downloadable'} onClick={() => void downloadDeviceModel()}>
              Download the on-device model
            </button>
          </div>
        </section>

        <section className="section" aria-labelledby="tests-h">
          <h2 id="tests-h">Test calls</h2>
          <div className="actions">
            {ROUTES.map((route) => (
              <button key={route} type="button" className="btn" disabled={Boolean(busy)} onClick={() => void composeTest(route)}>
                Compose: {route}
              </button>
            ))}
            <button type="button" className="btn" disabled={Boolean(busy)} onClick={() => void boardTest()}>
              Board from the sample PDF (cloud)
            </button>
          </div>
          {busy && !busy.startsWith('probe') && <p role="status">Running…</p>}
          {runs.length > 0 && (
            <table className="diag-table">
              <thead>
                <tr>
                  <th>Time</th>
                  <th>Test</th>
                  <th>Ran</th>
                  <th>Took</th>
                  <th>Result</th>
                </tr>
              </thead>
              <tbody>
                {runs.map((r, i) => (
                  <tr key={i}>
                    <td>{r.at}</td>
                    <td>{r.test}</td>
                    <td>{r.source}</td>
                    <td>{seconds(r.millis)}</td>
                    <td>{r.result}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </section>

        <section className="section" aria-labelledby="probe-h">
          <h2 id="probe-h">Guardrail probe ({resources.probe.cases.length} clinic phrases)</h2>
          <p className="section-note">
            Runs every phrase in shared/eval/guardrail-probe.json through the composer and the meaning check. Run it
            on-device only, with the network on and off.
          </p>
          <div className="actions">
            {ROUTES.map((route) => (
              <button key={route} type="button" className="btn" disabled={Boolean(busy)} onClick={() => void runProbe(route)}>
                Run probe: {route}
              </button>
            ))}
            <button type="button" className="btn btn-ink" disabled={runs.length === 0 && probe.length === 0} onClick={download}>
              Download report
            </button>
          </div>
          {progress && <p role="status">{progress}</p>}
          {summaries.length > 0 && (
            <table className="diag-table">
              <thead>
                <tr>
                  <th>Mode</th>
                  <th>Cases</th>
                  <th>Answered</th>
                  <th>On-device</th>
                  <th>With a faithful draft</th>
                  <th>Needed a second try</th>
                  <th>Median</th>
                </tr>
              </thead>
              <tbody>
                {summaries.map((s) => (
                  <tr key={s.route}>
                    <td>{s.route}</td>
                    <td>{s.cases}</td>
                    <td>{s.answered}</td>
                    <td>{s.onDevice}</td>
                    <td>{s.passing}</td>
                    <td>{s.repaired}</td>
                    <td>{seconds(s.median)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
          {probe.length > 0 && (
            <pre className="diag-pre">
              {probe
                .map((r) => `${r.route} ${r.caseId} ${r.outcome.source} ${seconds(r.outcome.millis)} | ${r.outcome.error ?? passingDrafts(r.outcome).map((d) => d.text).join(' | ')}`)
                .join('\n')}
            </pre>
          )}
        </section>
      </main>
    </>
  );
}
