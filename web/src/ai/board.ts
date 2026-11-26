// Clinic PDF -> visit board, in the cloud only (on-device models can't read PDFs).
import type { Topic, VisitBoard } from '../core/models';
import { BOARD_MODEL, boardModel } from './models';

export const MAX_PDF_BYTES = 15 * 1024 * 1024;

export class BoardError extends Error {}

export interface BuiltBoard {
  board: VisitBoard;
  millis: number;
  model: string;
}

export async function buildBoard(pdf: Blob): Promise<BuiltBoard> {
  if (pdf.size > MAX_PDF_BYTES) throw new BoardError('The PDF is larger than 15 MB.');
  const data = await toBase64(pdf);
  const pageCount = countPdfPages(new Uint8Array(await pdf.arrayBuffer()));
  const start = performance.now();
  const result = await boardModel().generateContent({
    contents: [
      {
        role: 'user',
        parts: [
          { type: 'inlineData', inlineData: { mimeType: 'application/pdf', data } },
          { type: 'text', text: 'Fill in the board from this clinic document.' },
        ],
      },
    ],
  });
  const millis = Math.round(performance.now() - start);
  let raw: unknown;
  try {
    raw = JSON.parse(result.response.text());
  } catch {
    throw new BoardError('The cloud model did not return a board.');
  }
  return { board: normalizeBoard(raw, pageCount), millis, model: BOARD_MODEL };
}

const LIMITS = { title: 60, label: 40, gloss: 140, word: 40, question: 90, phrase: 100 };

/** Something that looks like personal data the board must never carry (IDs, phone numbers, dates of birth). */
const PERSONAL = /\d{6,}|\b\d{3}[-\s.]\d{3}[-\s.]\d{3,4}\b|\b\d{1,2}[/.-]\d{1,2}[/.-]\d{2,4}\b|@/;

function clean(value: unknown, max: number): string {
  if (typeof value !== 'string') return '';
  const text = value.replace(/\s+/g, ' ').trim();
  if (!text || PERSONAL.test(text)) return '';
  return text.length > max ? `${text.slice(0, max - 1).trimEnd()}…` : text;
}

function uniqueStrings(values: unknown, max: number, limit: number, transform = (s: string) => s): string[] {
  if (!Array.isArray(values)) return [];
  const seen = new Set<string>();
  const out: string[] = [];
  for (const value of values) {
    const text = transform(clean(value, max));
    const key = text.toLowerCase();
    if (!text || seen.has(key)) continue;
    seen.add(key);
    out.push(text);
    if (out.length === limit) break;
  }
  return out;
}

const asQuestion = (s: string) => (!s || s.endsWith('?') ? s : `${s.replace(/[.!]+$/, '')}?`);

/**
 * Validates and tidies a board from the model: renumbers topic ids t1..tn, trims and dedupes
 * every list to the schema's limits, drops personal data, and keeps page numbers in range.
 */
export function normalizeBoard(raw: unknown, pageCount?: number): VisitBoard {
  if (!raw || typeof raw !== 'object') throw new BoardError('The board is empty.');
  const input = raw as { title?: unknown; topics?: unknown; youMayHear?: unknown };
  const idMap = new Map<string, string>();
  const topics: Topic[] = [];
  for (const entry of Array.isArray(input.topics) ? input.topics : []) {
    if (!entry || typeof entry !== 'object' || topics.length === 8) continue;
    const t = entry as Record<string, unknown>;
    const label = clean(t.label, LIMITS.label);
    if (!label || topics.some((x) => x.label.toLowerCase() === label.toLowerCase())) continue;
    const id = `t${topics.length + 1}`;
    if (typeof t.id === 'string') idMap.set(t.id, id);
    const pages = [...new Set((Array.isArray(t.pages) ? t.pages : []).map(Number))]
      .filter((p) => Number.isInteger(p) && p >= 1 && (!pageCount || p <= pageCount))
      .sort((a, b) => a - b)
      .slice(0, 4);
    topics.push({
      id,
      label,
      gloss: clean(t.gloss, LIMITS.gloss),
      pages,
      words: uniqueStrings(t.words, LIMITS.word, 5).filter((w) => w.toLowerCase() !== label.toLowerCase()),
      questions: uniqueStrings(t.questions, LIMITS.question, 3, asQuestion),
    });
  }
  if (topics.length === 0) throw new BoardError('The cloud model found nothing to put on the board.');

  const youMayHear: VisitBoard['youMayHear'] = [];
  for (const entry of Array.isArray(input.youMayHear) ? input.youMayHear : []) {
    if (!entry || typeof entry !== 'object' || youMayHear.length === 6) continue;
    const h = entry as Record<string, unknown>;
    const phrase = clean(h.phrase, LIMITS.phrase);
    const topicId = typeof h.topicId === 'string' ? idMap.get(h.topicId) : undefined;
    if (!phrase || !topicId || youMayHear.some((x) => x.phrase === phrase)) continue;
    youMayHear.push({ phrase, topicId });
  }

  return { title: clean(input.title, LIMITS.title) || 'Clinic visit', topics, youMayHear };
}

/** A cheap page count from the PDF's page objects; undefined when they are compressed away. */
export function countPdfPages(bytes: Uint8Array): number | undefined {
  let text = '';
  const step = 1 << 16;
  for (let i = 0; i < bytes.length; i += step) text += String.fromCharCode(...bytes.subarray(i, i + step));
  const count = (text.match(/\/Type\s*\/Page(?![a-zA-Z])/g) ?? []).length;
  return count > 0 ? count : undefined;
}

async function toBase64(blob: Blob): Promise<string> {
  const bytes = new Uint8Array(await blob.arrayBuffer());
  let binary = '';
  const step = 1 << 15;
  for (let i = 0; i < bytes.length; i += step) binary += String.fromCharCode(...bytes.subarray(i, i + step));
  return btoa(binary);
}
