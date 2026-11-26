// Review: check and change the board, see each topic's page in the handout, send it to a phone.
import { useEffect, useRef, useState, type FormEvent } from 'react';
import { Copy, DeviceMobile, Ear, FileText, Plus, Signpost, Trash, WarningCircle, X } from '@phosphor-icons/react';
import type { Topic, VisitBoard } from '../core/models';
import { getPdf, saveVisit, useVisit, type Visit } from '../data/visits';
import { clockTime, seconds, shortDate } from '../lib/format';
import { useOnline } from '../net';
import { Link } from '../router';
import { formatCode, shareBoard, ShareError, SHARE_HOURS } from '../share/share';
import { Inset, TopBar } from '../ui/parts';
import { NotFound } from './NotFound';

const MAX = { topics: 8, words: 5, questions: 3, hear: 6 };

export function Review({ visitId }: { visitId: string }) {
  const { loaded, visit } = useVisit(visitId);
  if (!loaded) return null;
  if (!visit) return <NotFound />;
  return <ReviewScreen key={visit.id} visit={visit} />;
}

function usePdfUrl(visit: Visit): string | undefined {
  const [url, setUrl] = useState<string>();
  useEffect(() => {
    if (visit.origin === 'code') return;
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

function ReviewScreen({ visit }: { visit: Visit }) {
  const [board, setBoard] = useState<VisitBoard>(visit.board);
  const [saved, setSaved] = useState(true);
  const [page, setPage] = useState(1);
  const pdfUrl = usePdfUrl(visit);
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);
  const latest = useRef(visit);
  latest.current = visit;

  const change = (next: VisitBoard) => {
    setBoard(next);
    setSaved(false);
    clearTimeout(timer.current);
    timer.current = setTimeout(() => {
      void saveVisit({ ...latest.current, board: next }).then(() => setSaved(true));
    }, 400);
  };
  useEffect(() => () => clearTimeout(timer.current), []);

  const updateTopic = (index: number, patch: Partial<Topic>) =>
    change({ ...board, topics: board.topics.map((t, i) => (i === index ? { ...t, ...patch } : t)) });

  const removeTopic = (index: number) => {
    const removed = board.topics[index];
    change({
      ...board,
      topics: board.topics.filter((_, i) => i !== index),
      youMayHear: board.youMayHear.filter((h) => h.topicId !== removed.id),
    });
  };

  const addTopic = () => {
    const used = new Set(board.topics.map((t) => t.id));
    let n = board.topics.length + 1;
    while (used.has(`t${n}`)) n++;
    change({ ...board, topics: [...board.topics, { id: `t${n}`, label: '', gloss: '', pages: [], words: [], questions: [] }] });
  };

  const id = encodeURIComponent(visit.id);
  return (
    <>
      <TopBar back={{ to: '/', label: 'Visits' }} title="Review your board">
        <span className="save-state" role="status">
          {saved ? 'Saved on this device' : 'Saving…'}
        </span>
        <Link className="btn btn-sign" to={`/visit/${id}/room`}>
          Open in the room
        </Link>
      </TopBar>
      <main id="main" tabIndex={-1} className="page">
        <h1 className="sr-only">Review your board: {board.title || 'Clinic visit'}</h1>
        <div className="review">
          <div className="review-main">
            <div className="field">
              <label className="field-label" htmlFor="title">
                Visit name
              </label>
              <input
                id="title"
                className="input title-input"
                value={board.title}
                maxLength={60}
                onChange={(e) => change({ ...board, title: e.target.value })}
              />
              <p className="muted">
                {visit.origin === 'pdf' && visit.build
                  ? `Built in the cloud from ${visit.pdfName} by ${visit.build.model} in ${seconds(visit.build.millis)} on ${shortDate(visit.createdAt)}.`
                  : visit.origin === 'code'
                    ? 'Opened from a share code. The handout stays on the device that built it.'
                    : 'The sample board, built from a fictional dental clinic’s handout.'}{' '}
                Check that it matches your visit; nothing here is medical advice.
              </p>
            </div>

            <section className="section" aria-labelledby="topics-h">
              <h2 id="topics-h">
                <Inset icon={Signpost} size="sm" />
                Topics
              </h2>
              {board.topics.map((topic, index) => (
                <TopicEditor
                  key={topic.id}
                  topic={topic}
                  currentPage={page}
                  hasPdf={Boolean(pdfUrl)}
                  onChange={(patch) => updateTopic(index, patch)}
                  onRemove={() => removeTopic(index)}
                  onPage={setPage}
                />
              ))}
              {board.topics.length < MAX.topics && (
                <div className="actions">
                  <button type="button" className="btn" onClick={addTopic}>
                    <Plus weight="bold" aria-hidden="true" />
                    Add a topic
                  </button>
                </div>
              )}
            </section>

            <HearEditor board={board} onChange={change} />
            <ShareBox visit={visit} board={board} />
          </div>

          {visit.origin !== 'code' && (
            <aside className="handout" aria-label="The clinic’s handout">
              <p className="field-label">
                {visit.pdfName ?? 'Handout'} · page {page}
                {visit.pdfPages ? ` of ${visit.pdfPages}` : ''}
              </p>
              {pdfUrl ? (
                <iframe key={page} title={`Handout, page ${page}`} src={`${pdfUrl}#page=${page}&view=FitH`} />
              ) : (
                <p className="muted">The handout isn’t stored on this device.</p>
              )}
            </aside>
          )}
        </div>
      </main>
    </>
  );
}

function ListEditor({
  label,
  items,
  max,
  placeholder,
  onChange,
}: {
  label: string;
  items: string[];
  max: number;
  placeholder: string;
  onChange: (items: string[]) => void;
}) {
  const [draft, setDraft] = useState('');
  const add = (event: FormEvent) => {
    event.preventDefault();
    const text = draft.replace(/\s+/g, ' ').trim();
    if (!text || items.some((i) => i.toLowerCase() === text.toLowerCase())) return;
    onChange([...items, text]);
    setDraft('');
  };
  return (
    <div className="field">
      <span className="field-label">{label}</span>
      <ul className="edit-list">
        {items.map((item) => (
          <li key={item} className="edit-chip">
            {item}
            <button type="button" className="chip-remove" aria-label={`Remove ${item}`} onClick={() => onChange(items.filter((i) => i !== item))}>
              <X weight="bold" aria-hidden="true" />
            </button>
          </li>
        ))}
      </ul>
      {items.length < max && (
        <form className="add-row" onSubmit={add}>
          <input className="input" value={draft} placeholder={placeholder} aria-label={`Add to ${label.toLowerCase()}`} onChange={(e) => setDraft(e.target.value)} />
          <button type="submit" className="btn" disabled={!draft.trim()}>
            <Plus weight="bold" aria-hidden="true" />
            Add
          </button>
        </form>
      )}
    </div>
  );
}

function TopicEditor({
  topic,
  currentPage,
  hasPdf,
  onChange,
  onRemove,
  onPage,
}: {
  topic: Topic;
  currentPage: number;
  hasPdf: boolean;
  onChange: (patch: Partial<Topic>) => void;
  onRemove: () => void;
  onPage: (page: number) => void;
}) {
  const labelId = `label-${topic.id}`;
  return (
    <article className="edit-topic" aria-labelledby={labelId}>
      <div className="edit-topic-head">
        <div className="field">
          <label className="field-label" id={labelId} htmlFor={`${labelId}-input`}>
            Topic
          </label>
          <input id={`${labelId}-input`} className="input label-input" value={topic.label} maxLength={40} onChange={(e) => onChange({ label: e.target.value })} />
        </div>
        <button type="button" className="btn btn-quiet" onClick={onRemove}>
          <Trash weight="bold" aria-hidden="true" />
          Remove topic
        </button>
      </div>
      {topic.pages.length > 0 && (
        <div className="pages-row">
          <span className="field-label">In the handout:</span>
          {topic.pages.map((p) =>
            hasPdf ? (
              <button key={p} type="button" className="btn page-btn" aria-current={currentPage === p} onClick={() => onPage(p)}>
                <FileText weight="fill" aria-hidden="true" />
                Page {p}
              </button>
            ) : (
              <span key={p} className="muted">
                Page {p}
              </span>
            ),
          )}
        </div>
      )}
      <div className="field">
        <label className="field-label" htmlFor={`gloss-${topic.id}`}>
          What it is, in plain words
        </label>
        <input id={`gloss-${topic.id}`} className="input" value={topic.gloss} maxLength={140} onChange={(e) => onChange({ gloss: e.target.value })} />
      </div>
      <ListEditor label="Words to tap" items={topic.words} max={MAX.words} placeholder="e.g. bite block" onChange={(words) => onChange({ words })} />
      <ListEditor
        label="Questions to tap"
        items={topic.questions}
        max={MAX.questions}
        placeholder="e.g. How loud is it?"
        onChange={(questions) => onChange({ questions: questions.map((q) => (q.endsWith('?') ? q : `${q}?`)) })}
      />
    </article>
  );
}

function HearEditor({ board, onChange }: { board: VisitBoard; onChange: (board: VisitBoard) => void }) {
  const update = (index: number, patch: Partial<VisitBoard['youMayHear'][number]>) =>
    onChange({ ...board, youMayHear: board.youMayHear.map((h, i) => (i === index ? { ...h, ...patch } : h)) });
  const topics = board.topics.filter((t) => t.label.trim());
  return (
    <section className="section" aria-labelledby="hear-h">
      <h2 id="hear-h">
        <Inset icon={Ear} size="sm" />
        You may hear
      </h2>
      <p className="section-note">Things staff may say. In the room, tapping one tells the AI what you are answering.</p>
      {board.youMayHear.map((h, index) => (
        <div className="hear-row" key={index}>
          <input
            className="input"
            aria-label={`Phrase ${index + 1}`}
            value={h.phrase}
            maxLength={100}
            onChange={(e) => update(index, { phrase: e.target.value })}
          />
          <select className="select" aria-label={`Topic for phrase ${index + 1}`} value={h.topicId} onChange={(e) => update(index, { topicId: e.target.value })}>
            {topics.map((t) => (
              <option key={t.id} value={t.id}>
                {t.label}
              </option>
            ))}
          </select>
          <button
            type="button"
            className="btn btn-icon"
            aria-label={`Remove phrase ${index + 1}`}
            onClick={() => onChange({ ...board, youMayHear: board.youMayHear.filter((_, i) => i !== index) })}
          >
            <Trash weight="bold" aria-hidden="true" />
          </button>
        </div>
      ))}
      {board.youMayHear.length < MAX.hear && topics.length > 0 && (
        <div className="actions">
          <button
            type="button"
            className="btn"
            onClick={() => onChange({ ...board, youMayHear: [...board.youMayHear, { phrase: '', topicId: topics[0].id }] })}
          >
            <Plus weight="bold" aria-hidden="true" />
            Add a phrase
          </button>
        </div>
      )}
    </section>
  );
}

function ShareBox({ visit, board }: { visit: Visit; board: VisitBoard }) {
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [copied, setCopied] = useState(false);
  const online = useOnline();
  const share = visit.share && visit.share.expiresAt > Date.now() ? visit.share : undefined;

  const send = async () => {
    setBusy(true);
    setError('');
    setCopied(false);
    try {
      const cleaned: VisitBoard = {
        ...board,
        topics: board.topics.filter((t) => t.label.trim()),
        youMayHear: board.youMayHear.filter((h) => h.phrase.trim()),
      };
      const result = await shareBoard(cleaned);
      await saveVisit({ ...visit, board, share: result });
    } catch (e) {
      setError(e instanceof ShareError ? e.message : 'The board couldn’t be shared. Try again in a moment.');
    } finally {
      setBusy(false);
    }
  };

  return (
    <section className="section" aria-labelledby="share-h">
      <h2 id="share-h">
        <Inset icon={DeviceMobile} size="sm" />
        Send to my phone
      </h2>
      <div className="share-box">
        {share ? (
          <>
            <p>In SayAhead on your iPhone, tap “Open a board from a code” and type:</p>
            <p className="code-display" aria-label={`Code ${share.code.split('').join(' ')}`}>
              {formatCode(share.code)}
            </p>
            <p className="muted">
              Works until {clockTime(share.expiresAt)} on {shortDate(share.expiresAt)} ({SHARE_HOURS} hours). Only the board’s
              words are shared, never what you say.
            </p>
            <div className="actions">
              <button
                type="button"
                className="btn"
                onClick={() => {
                  void navigator.clipboard?.writeText(share.code).then(() => setCopied(true));
                }}
              >
                <Copy weight="bold" aria-hidden="true" />
                {copied ? 'Copied' : 'Copy code'}
              </button>
              <button type="button" className="btn btn-quiet" disabled={busy || !online} onClick={() => void send()}>
                Send the latest changes (new code)
              </button>
            </div>
          </>
        ) : (
          <>
            <p>
              Get a 6-character code to open this board on your phone. The code works for {SHARE_HOURS} hours. Only the
              board’s words are shared, never what you say in the room.
            </p>
            <div className="actions">
              <button type="button" className="btn btn-ink btn-lg" disabled={busy || !online} onClick={() => void send()}>
                <DeviceMobile weight="fill" aria-hidden="true" />
                {busy ? 'Getting a code…' : 'Get a code'}
              </button>
            </div>
            {!online && <p className="muted">Sharing needs the internet.</p>}
          </>
        )}
        {error && (
          <div className="notice notice-error" role="alert">
            <Inset icon={WarningCircle} size="sm" />
            <p>{error}</p>
          </div>
        )}
      </div>
    </section>
  );
}
