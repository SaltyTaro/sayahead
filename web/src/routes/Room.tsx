// The room: tap tiles, draft on Gemini Nano (cloud if this browser has none), check, speak or show.
// Stop, Wait and Speak as is never touch a model.
import { useEffect, useMemo, useRef, useState } from 'react';
import {
  ArrowLeft,
  ArrowRight,
  ChatCircleText,
  CheckCircle,
  Cloud,
  Cpu,
  Ear,
  Eye,
  FileText,
  Heartbeat,
  Hourglass,
  ListBullets,
  Question,
  Signpost,
  SpeakerHigh,
  Timer,
  Trash,
  WarningCircle,
  X,
} from '@phosphor-icons/react';
import { compose, failureText, hiddenDrafts, passingDrafts, type ComposeOutcome, type Source } from '../ai/composer';
import { benchMessage, benchmark, messageNumber, type BenchMessage } from '../bench/benchmark';
import { useTapMeter, type Reading } from '../bench/meter';
import { addTrial } from '../bench/trials';
import { plainReason } from '../ai/errors';
import { useDevice } from '../ai/device';
import { addLog, loadLog, type How } from '../data/log';
import { getPdf, samplePdfUrl, SAMPLE_ID, useVisit, type Visit } from '../data/visits';
import { displayOf, type ChosenItem, type CoreTile } from '../core/models';
import { templateSentence } from '../core/template';
import { plural, seconds } from '../lib/format';
import { resign } from '../lib/resign';
import { resources } from '../resources';
import { Link } from '../router';
import { speak, stopSpeaking } from '../speech';
import { AiStatus, Inset, Tile, TopBar } from '../ui/parts';
import { SignBand } from '../ui/SignBand';
import { sayImmediate } from './immediate';
import { NotFound } from './NotFound';
import { ShowMode } from './ShowMode';

interface Saying {
  text: string;
  original: string;
  how: How;
  source?: Source;
}

const keyOf = (item: ChosenItem) => (item.type === 'core' ? `core:${item.tile.id}` : `${item.type}:${item.text.toLowerCase()}`);

const isRefusal = (item: ChosenItem) => item.type === 'core' && item.tile.polarity === 'negative';

/** The room for a visit; with benchId, the sample room running one timed benchmark message. */
export function Room({ visitId, benchId }: { visitId: string; benchId?: string }) {
  const { loaded, visit } = useVisit(visitId);
  const bench = benchId ? benchMessage(benchId) : undefined;
  useEffect(() => {
    void loadLog(visitId);
  }, [visitId]);
  if (!loaded) return null;
  if (!visit || (benchId && !bench)) return <NotFound />;
  return <RoomScreen key={benchId ?? visit.id} visit={visit} bench={bench} />;
}

function usePageUrl(visit: Visit): string | undefined {
  const [url, setUrl] = useState<string | undefined>(visit.id === SAMPLE_ID ? samplePdfUrl : undefined);
  useEffect(() => {
    if (visit.id === SAMPLE_ID || visit.origin !== 'pdf') return;
    let objectUrl: string | undefined;
    let cancelled = false;
    void getPdf(visit.id).then((blob) => {
      if (!blob || cancelled) return;
      objectUrl = URL.createObjectURL(blob);
      setUrl(objectUrl);
    });
    return () => {
      cancelled = true;
      if (objectUrl) URL.revokeObjectURL(objectUrl);
    };
  }, [visit.id, visit.origin]);
  return url;
}

function RoomScreen({ visit, bench }: { visit: Visit; bench?: BenchMessage }) {
  const board = visit.board;
  const [chosen, setChosen] = useState<ChosenItem[]>([]);
  const [typed, setTyped] = useState('');
  const [heard, setHeard] = useState(bench?.staffSaid ?? '');
  const [recorded, setRecorded] = useState<Reading | null>(null);
  // Taps and time from the first tap of a message to Speak or Show, for the log and the benchmark.
  const meter = useTapMeter();
  const [outcome, setOutcome] = useState<ComposeOutcome | null>(null);
  const [composing, setComposing] = useState(false);
  const [saying, setSaying] = useState<Saying | null>(null);
  const [showing, setShowing] = useState<string | null>(null);
  const [sayText, setSayText] = useState('');
  const [lastSaid, setLastSaid] = useState('');
  const [announcement, setAnnouncement] = useState('');
  const generation = useRef(0);
  const typedRef = useRef<HTMLTextAreaElement>(null);
  const composerRef = useRef<HTMLElement>(null);
  const device = useDevice();
  const pdfUrl = usePageUrl(visit);

  const hasMessage = chosen.length > 0 || typed.trim() !== '';
  const template = useMemo(() => templateSentence(chosen, typed), [chosen, typed]);
  const selected = useMemo(() => new Set(chosen.map(keyOf)), [chosen]);

  const toggle = (item: ChosenItem) => {
    meter.tap();
    const key = keyOf(item);
    setChosen((prev) => (prev.some((c) => keyOf(c) === key) ? prev.filter((c) => keyOf(c) !== key) : [...prev, item]));
    setOutcome(null);
  };

  const remove = (item: ChosenItem) => {
    meter.tap();
    setChosen((prev) => prev.filter((c) => keyOf(c) !== keyOf(item)));
    setOutcome(null);
  };

  const clearMessage = () => {
    generation.current += 1;
    meter.reset();
    setChosen([]);
    setTyped('');
    setHeard(bench?.staffSaid ?? '');
    setOutcome(null);
    setComposing(false);
  };

  /** Logs what was said with its taps and time; in a benchmark run, records the run instead. */
  const record = (text: string, how: How, extra: { source?: Source; edited?: boolean; shown?: boolean } = {}) => {
    meter.tap();
    const reading = meter.read();
    if (bench) {
      void addTrial({ messageId: bench.id, mode: 'sayahead', ...reading, text, how, source: extra.source });
      setRecorded(reading);
      setAnnouncement(`Recorded: ${plural(reading.taps, 'tap')} in ${seconds(reading.millis)}.`);
    } else {
      void addLog(visit.id, { text, how, ...extra, ...reading });
    }
  };

  const immediate = (id: 'stop' | 'wait') => {
    const text = sayImmediate(visit.id, id);
    resign(() => setLastSaid(text));
  };

  const focusTyping = () => {
    if (saying) setSaying(null);
    requestAnimationFrame(() => {
      typedRef.current?.focus();
      typedRef.current?.scrollIntoView({ block: 'center' });
    });
  };

  const draft = async () => {
    if (!hasMessage || composing) return;
    meter.tap();
    setRecorded(null);
    const mine = ++generation.current;
    setAnnouncement('');
    resign(() => {
      setComposing(true);
      setOutcome(null);
    });
    const result = await compose({ visitTitle: board.title, heard, chosen, typed }, 'prefer-on-device');
    if (mine !== generation.current) return;
    resign(() => {
      setComposing(false);
      setOutcome(result);
    });
    const passing = passingDrafts(result).length;
    const where = result.source === 'on-device' ? 'on this device' : 'in the cloud';
    setAnnouncement(
      result.source === 'error'
        ? 'AI is not available right now. Your tiles-only sentence is ready.'
        : passing > 0
          ? `${plural(passing, 'draft')} ready, made ${where} in ${seconds(result.millis)}.`
          : 'No draft kept everything you chose. Your tiles-only sentence is ready.',
    );
    if (window.matchMedia('(max-width: 1023px)').matches) {
      composerRef.current?.querySelector('.results')?.scrollIntoView({ block: 'start' });
    }
  };

  const speakAsIs = () => {
    if (!hasMessage) return;
    const text = template;
    void speak(text);
    record(text, chosen.length ? 'tiles' : 'typed');
    resign(() => {
      setLastSaid(text);
      clearMessage();
    });
  };

  const openSay = (text: string, how: How, source?: Source) => {
    meter.tap();
    stopSpeaking();
    resign(() => {
      setSaying({ text, original: text, how, source });
      setSayText(text);
    });
    window.scrollTo(0, 0);
  };

  const finishSaying = (text: string) => {
    resign(() => {
      setSaying(null);
      setLastSaid(text);
      clearMessage();
    });
  };

  const sayNow = (text: string) => {
    if (!saying || !text.trim()) return;
    void speak(text);
    record(text, saying.how, { source: saying.source, edited: text !== saying.original });
    finishSaying(text);
  };

  const showNow = (text: string) => {
    if (!saying || !text.trim()) return;
    record(text, saying.how, { source: saying.source, edited: text !== saying.original, shown: true });
    // Fullscreen needs the click itself as the user gesture.
    document.documentElement.requestFullscreen?.().catch(() => undefined);
    setShowing(text);
  };

  const sign = (() => {
    if (saying) {
      return (
        <>
          <span className="band-sign-text band-say-text">{sayText.trim() || '…'}</span>
        </>
      );
    }
    if (composing) {
      return (
        <>
          <Inset icon={Hourglass} />
          <span className="band-sign-text">Drafting {device.kind === 'available' ? 'on this device' : 'in the cloud'}…</span>
        </>
      );
    }
    if (heard) {
      return (
        <>
          <Inset icon={Ear} />
          <span className="band-sign-text">
            Staff said <b>“{heard}”</b>
          </span>
          <button type="button" className="btn" aria-label="Clear what staff said" onClick={() => resign(() => setHeard(''))}>
            <X weight="bold" aria-hidden="true" />
          </button>
        </>
      );
    }
    if (lastSaid) {
      return (
        <>
          <Inset icon={SpeakerHigh} />
          <span className="band-sign-text">
            You said <b>“{lastSaid}”</b>
          </span>
        </>
      );
    }
    return (
      <span className="band-sign-hint">
        Tap what you mean, then <b>Draft</b> or <b>Speak as is</b>.
      </span>
    );
  })();

  return (
    <>
      <TopBar back={bench ? { to: '/benchmark', label: 'Benchmark' } : { to: '/', label: 'Visits' }} title={board.title}>
        <AiStatus />
        {!bench && (
          <Link className="btn btn-frame" to={`/visit/${encodeURIComponent(visit.id)}/log`} aria-label="What I said">
            <ListBullets weight="bold" aria-hidden="true" />
            <span className="narrow-hide">What I said</span>
          </Link>
        )}
      </TopBar>
      <SignBand saying={Boolean(saying)} onStop={() => immediate('stop')} onWait={() => immediate('wait')} onType={focusTyping}>
        {sign}
      </SignBand>
      <p className="sr-only" aria-live="polite">
        {announcement}
      </p>
      <main id="main" tabIndex={-1} className="room">
        <h1 className="sr-only">{board.title}: in the room</h1>
        {saying ? (
          <SayPanel
            saying={saying}
            text={sayText}
            onText={(text) => {
              meter.tap();
              setSayText(text);
            }}
            onSpeak={sayNow}
            onShow={showNow}
            onBack={() => {
              meter.tap();
              resign(() => setSaying(null));
            }}
          />
        ) : (
          <>
            <section className="composer" ref={composerRef} aria-label="Your message">
              {bench && <BenchPlate bench={bench} recorded={recorded} />}
              {heard && (
                <p className="heard-plate">
                  <Inset icon={Ear} size="sm" />
                  <span>
                    Staff said <b>“{heard}”</b>
                  </span>
                </p>
              )}
              <div className="message" aria-label="Your tiles, in order" role="group">
                {chosen.length === 0 ? (
                  <p className="message-empty">
                    <Inset icon={ArrowRight} />
                    <span className="narrow-hide">Tap what staff said, or what you mean. Your tiles line up here.</span>
                    <span className="narrow-only">Tap tiles below. They line up here.</span>
                  </p>
                ) : (
                  chosen.map((item) => (
                    <span key={keyOf(item)} className={`chip${isRefusal(item) ? ' chip-refusal' : ''}`}>
                      {displayOf(item)}
                      <button type="button" className="chip-remove" aria-label={`Remove ${displayOf(item)}`} onClick={() => remove(item)}>
                        <X weight="bold" aria-hidden="true" />
                      </button>
                    </span>
                  ))
                )}
              </div>
              <div className="field">
                <label className="field-label" htmlFor="typed">
                  Your own words (optional)
                </label>
                <textarea
                  id="typed"
                  ref={typedRef}
                  className="textarea typed-input"
                  rows={2}
                  value={typed}
                  onChange={(e) => {
                    meter.tap();
                    setTyped(e.target.value);
                    setOutcome(null);
                  }}
                />
              </div>
              <div className="compose-actions">
                <button type="button" className="btn" disabled={!hasMessage} onClick={speakAsIs}>
                  <SpeakerHigh weight="fill" aria-hidden="true" />
                  Speak as is
                </button>
                <button type="button" className="btn btn-ink" disabled={!hasMessage || composing} onClick={() => void draft()}>
                  <ChatCircleText weight="fill" aria-hidden="true" />
                  {composing ? 'Drafting…' : 'Draft'}
                </button>
                <button
                  type="button"
                  className="btn btn-icon"
                  aria-label="Clear message"
                  disabled={!hasMessage && !heard}
                  onClick={() => resign(clearMessage)}
                >
                  <Trash weight="bold" aria-hidden="true" />
                </button>
              </div>
              <Results composing={composing} outcome={outcome} deviceReady={device.kind === 'available'} onPick={openSay} />
            </section>
            <BoardPane
              visit={visit}
              pdfUrl={pdfUrl}
              selected={selected}
              heard={heard}
              onToggle={toggle}
              onHeard={(phrase) => {
                meter.tap();
                resign(() => setHeard((h) => (h === phrase ? '' : phrase)));
              }}
            />
            {hasMessage && (
              <div className="dock on-dark">
                <span className="dock-count">{template}</span>
                <button type="button" className="btn btn-sign" disabled={composing} onClick={() => void draft()}>
                  {composing ? 'Drafting…' : 'Draft'}
                </button>
              </div>
            )}
          </>
        )}
      </main>
      {showing && (
        <ShowMode
          text={showing}
          onDone={() => {
            const text = showing;
            setShowing(null);
            finishSaying(text);
          }}
        />
      )}
    </>
  );
}

function BenchPlate({ bench, recorded }: { bench: BenchMessage; recorded: Reading | null }) {
  return (
    <div className="bench-plate">
      <p className="bench-plate-want">
        <Inset icon={Timer} size="sm" />
        <span>
          Message {messageNumber(bench)} of {benchmark.messages.length}. Get this across: <b>“{bench.want}”</b>
        </span>
      </p>
      {recorded ? (
        <p className="bench-plate-note">
          <b>
            Recorded: {plural(recorded.taps, 'tap')} in {seconds(recorded.millis)}.
          </b>{' '}
          <Link to="/benchmark">Back to the benchmark</Link>
        </p>
      ) : (
        <p className="bench-plate-note">The clock starts at your first tap and stops when you speak or show.</p>
      )}
    </div>
  );
}

function Results({
  composing,
  outcome,
  deviceReady,
  onPick,
}: {
  composing: boolean;
  outcome: ComposeOutcome | null;
  deviceReady: boolean;
  onPick: (text: string, how: How, source?: Source) => void;
}) {
  if (composing) {
    return (
      <div className="results">
        <p className="drafting">
          <Inset icon={Hourglass} size="sm" />
          Drafting {deviceReady ? 'on this device' : 'in the cloud'}…
        </p>
      </div>
    );
  }
  if (!outcome) return null;
  const passing = passingDrafts(outcome);
  const hidden = hiddenDrafts(outcome);
  const failed = outcome.source === 'error';
  return (
    <div className="results">
      {failed ? (
        <div className="notice">
          <Inset icon={WarningCircle} size="sm" />
          <p>AI isn’t available right now ({plainReason(outcome.error)}). Your tiles-only sentence below still works.</p>
        </div>
      ) : (
        <p className="results-meta">
          <Inset icon={outcome.source === 'on-device' ? Cpu : Cloud} size="xs" />
          {outcome.source === 'on-device' ? 'On this device' : 'Cloud'} · {outcome.model} · {seconds(outcome.millis)}
          {outcome.firstAttempt ? ' · second try' : ''} · checked against your tiles
          {outcome.fallback ? ' · on-device failed, so the cloud answered' : ''}
        </p>
      )}
      {passing.map((draft, i) => (
        <button key={draft.text} type="button" className="draft" onClick={() => onPick(draft.text, 'draft', outcome.source as Source)}>
          <span className="draft-n" aria-hidden="true">
            {i + 1}
          </span>
          <span>{draft.text}</span>
        </button>
      ))}
      {!failed && passing.length === 0 && (
        <p className="muted">No draft kept everything you chose, so none is offered. Your tiles-only sentence is below.</p>
      )}
      <button type="button" className="draft draft-template" onClick={() => onPick(outcome.template, 'tiles')}>
        <span className="draft-n" aria-hidden="true">
          —
        </span>
        <span>
          <span className="draft-tag">Tiles only, no AI</span>
          {outcome.template}
        </span>
      </button>
      {hidden.length > 0 && (
        <details className="hidden-drafts">
          <summary>
            <Inset icon={Eye} size="xs" />
            {plural(hidden.length, 'draft')} hidden by the meaning check
          </summary>
          <ul>
            {hidden.map((draft, i) => (
              <li key={`${i}-${draft.text}`}>
                <s>{draft.text}</s>
                <br />
                It {[...new Set(draft.failures.map(failureText))].join(', and ')}.
              </li>
            ))}
          </ul>
        </details>
      )}
    </div>
  );
}

const SECTIONS: { key: 'responses' | 'feelings' | 'questions'; title: string; icon: typeof CheckCircle }[] = [
  { key: 'responses', title: 'Answers', icon: CheckCircle },
  { key: 'feelings', title: 'Feelings and needs', icon: Heartbeat },
  { key: 'questions', title: 'Questions', icon: Question },
];

function BoardPane({
  visit,
  pdfUrl,
  selected,
  heard,
  onToggle,
  onHeard,
}: {
  visit: Visit;
  pdfUrl?: string;
  selected: Set<string>;
  heard: string;
  onToggle: (item: ChosenItem) => void;
  onHeard: (phrase: string) => void;
}) {
  const board = visit.board;
  const core = (tile: CoreTile): ChosenItem => ({ type: 'core', tile });
  const term = (text: string): ChosenItem => ({ type: 'term', text });
  const question = (text: string): ChosenItem => ({ type: 'question', text });
  const pressed = (item: ChosenItem) => selected.has(keyOf(item));
  const topics = board.topics.filter((t) => t.label.trim());

  return (
    <section className="board" aria-label="Board">
      {board.youMayHear.length > 0 && (
        <div className="board-section">
          <h2>
            <Inset icon={Ear} size="sm" />
            You may hear
          </h2>
          <div className="tiles">
            {board.youMayHear.map((h) => (
              <Tile key={h.phrase} className="tile-heard" label={h.phrase} pressed={heard === h.phrase} onToggle={() => onHeard(h.phrase)} />
            ))}
          </div>
        </div>
      )}
      {SECTIONS.map((section) => (
        <div className="board-section" key={section.key}>
          <h2>
            <Inset icon={section.icon} size="sm" />
            {section.title}
          </h2>
          <div className="tiles">
            {resources.tiles[section.key].map((tile) => (
              <Tile key={tile.id} label={tile.label} pressed={pressed(core(tile))} onToggle={() => onToggle(core(tile))} />
            ))}
          </div>
        </div>
      ))}
      <div className="board-section">
        <h2>
          <Inset icon={Signpost} size="sm" />
          This visit
        </h2>
        <div className="topics">
          {topics.map((topic) => (
            <article className="topic" key={topic.id} aria-label={topic.label}>
              <div className="topic-head">
                <Tile label={topic.label} pressed={pressed(term(topic.label))} onToggle={() => onToggle(term(topic.label))} />
                {topic.pages.length > 0 &&
                  (pdfUrl ? (
                    <a
                      className="page-link"
                      href={`${pdfUrl}#page=${topic.pages[0]}`}
                      target="_blank"
                      rel="noreferrer"
                    >
                      <FileText weight="fill" aria-hidden="true" />
                      p. {topic.pages.join(', ')}
                      <span className="sr-only">: open the handout at this page (new tab)</span>
                    </a>
                  ) : (
                    <span className="muted">p. {topic.pages.join(', ')}</span>
                  ))}
              </div>
              {topic.gloss && <p className="gloss">{topic.gloss}</p>}
              <div className="tiles">
                {topic.words.filter(Boolean).map((word) => (
                  <Tile key={`w-${word}`} label={word} pressed={pressed(term(word))} onToggle={() => onToggle(term(word))} />
                ))}
                {topic.questions.filter(Boolean).map((q) => (
                  <Tile key={`q-${q}`} label={q} pressed={pressed(question(q))} onToggle={() => onToggle(question(q))} />
                ))}
              </div>
            </article>
          ))}
        </div>
      </div>
    </section>
  );
}

function SayPanel({
  saying,
  text,
  onText,
  onSpeak,
  onShow,
  onBack,
}: {
  saying: Saying;
  text: string;
  onText: (text: string) => void;
  onSpeak: (text: string) => void;
  onShow: (text: string) => void;
  onBack: () => void;
}) {
  const ref = useRef<HTMLTextAreaElement>(null);
  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    el.focus();
    el.setSelectionRange(el.value.length, el.value.length);
  }, []);
  const origin =
    saying.how === 'tiles' ? 'tiles only, no AI' : saying.source === 'on-device' ? 'drafted on this device' : 'drafted in the cloud';
  return (
    <section className="say" aria-labelledby="say-label">
      <div className="say-main">
        <label id="say-label" className="field-label" htmlFor="say-text">
          Your words · {origin}
          {text !== saying.original ? ' · edited' : ''}
        </label>
        <textarea
          id="say-text"
          ref={ref}
          className="say-text"
          value={text}
          onChange={(e) => onText(e.target.value)}
          onKeyDown={(e) => {
            if (e.key === 'Escape') onBack();
          }}
        />
        <p className="muted">The band above shows your words as they will be spoken. Change them here first if you need to.</p>
      </div>
      <div className="say-rail">
        <button type="button" className="btn btn-ink" disabled={!text.trim()} onClick={() => onSpeak(text.trim())}>
          <Inset icon={SpeakerHigh} tone="sign" />
          Speak
        </button>
        <button type="button" className="btn" disabled={!text.trim()} onClick={() => onShow(text.trim())}>
          <Inset icon={Eye} />
          Show on screen
        </button>
        <button type="button" className="btn" onClick={onBack}>
          <Inset icon={ArrowLeft} />
          Back to tiles
        </button>
      </div>
    </section>
  );
}
