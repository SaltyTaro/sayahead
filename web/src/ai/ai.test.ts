import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { parseLines } from './lines';
import { plainReason } from './errors';
import { countPdfPages, normalizeBoard } from './board';
import { failureText, hiddenDrafts, passingDrafts, type ComposeOutcome } from './composer';
import { resources } from '../resources';

describe('parseLines', () => {
  it('drops numbering, bullets, quotes and the echoed header', () => {
    const text = 'Drafts:\n1. "Please stop, it’s too cold."\n- Stop, I’m cold.\n• “Could you stop? I feel cold.”\n4. extra';
    expect(parseLines(text)).toEqual(['Please stop, it’s too cold.', 'Stop, I’m cold.', 'Could you stop? I feel cold.']);
  });
  it('keeps plain lines and skips blanks', () => {
    expect(parseLines('\nNot yet.\n\nNo scan yet.\r\n')).toEqual(['Not yet.', 'No scan yet.']);
  });
});

describe('normalizeBoard', () => {
  it('accepts the sample board unchanged', () => {
    expect(normalizeBoard(resources.sampleBoard, 4)).toEqual(resources.sampleBoard);
  });

  it('renumbers ids, maps youMayHear, trims lists and drops personal data', () => {
    const board = normalizeBoard(
      {
        title: '  Physio   assessment ',
        topics: [
          { id: 'a', label: 'Stretching', gloss: 'Gentle stretches.', pages: [2, 2, 9, 0], words: ['mat', 'Mat', 'call 555-123-4567', 'Stretching'], questions: ['Will it hurt', 'Can I rest?'] },
          { id: 'b', label: 'stretching', gloss: 'dupe', pages: [1], words: [], questions: [] },
          { id: 'c', label: 'Patient ID 12345678', gloss: '', pages: [], words: [], questions: [] },
          { id: 'd', label: 'Heat pack', gloss: 'A warm pack.', pages: [3], words: ['warm'], questions: [] },
        ],
        youMayHear: [
          { phrase: 'Lie on the mat.', topicId: 'a' },
          { phrase: 'Unknown topic.', topicId: 'zzz' },
          { phrase: 'This may feel warm.', topicId: 'd' },
        ],
      },
      4,
    );
    expect(board.title).toBe('Physio assessment');
    expect(board.topics.map((t) => [t.id, t.label])).toEqual([
      ['t1', 'Stretching'],
      ['t2', 'Heat pack'],
    ]);
    expect(board.topics[0].pages).toEqual([2]);
    expect(board.topics[0].words).toEqual(['mat']);
    expect(board.topics[0].questions).toEqual(['Will it hurt?', 'Can I rest?']);
    expect(board.youMayHear).toEqual([
      { phrase: 'Lie on the mat.', topicId: 't1' },
      { phrase: 'This may feel warm.', topicId: 't2' },
    ]);
  });

  it('rejects an empty board', () => {
    expect(() => normalizeBoard({ title: 'x', topics: [], youMayHear: [] })).toThrow();
    expect(() => normalizeBoard(null)).toThrow();
  });
});

describe('normalizeBoard: shared vectors (shared/eval/board-cases.json)', () => {
  const path = fileURLToPath(new URL('../../../shared/eval/board-cases.json', import.meta.url));
  const { cases } = JSON.parse(readFileSync(path, 'utf8')) as {
    cases: { id: string; pageCount?: number; input: unknown; expect?: unknown; expectError?: boolean }[];
  };
  for (const c of cases) {
    it(c.id, () => {
      if (c.expectError) expect(() => normalizeBoard(c.input, c.pageCount)).toThrow();
      else expect(normalizeBoard(c.input, c.pageCount)).toEqual(c.expect);
    });
  }
});

describe('countPdfPages', () => {
  it('counts the sample handout pages', () => {
    const path = fileURLToPath(new URL('../../../shared/sample/clinic-handout.pdf', import.meta.url));
    expect(countPdfPages(new Uint8Array(readFileSync(path)))).toBe(4);
  });
});

describe('outcome helpers', () => {
  const outcome: ComposeOutcome = {
    drafts: [
      { text: 'Not yet. The scan is noisy.', pass: true, failures: [] },
      { text: 'not yet. the scan is noisy.', pass: true, failures: [] },
      { text: 'How loud is it?', pass: false, failures: [{ rule: 'no-added-question' }] },
    ],
    firstAttempt: [{ text: 'Okay.', pass: false, failures: [{ rule: 'keeps-tile', tile: 'Not yet' }] }],
    source: 'on-device',
    model: 'Gemini Nano',
    millis: 900,
    template: 'Not yet. 3D scan. Noise.',
  };
  it('dedupes passing drafts case-insensitively', () => {
    expect(passingDrafts(outcome).map((d) => d.text)).toEqual(['Not yet. The scan is noisy.']);
  });
  it('lists hidden drafts from both attempts with plain reasons', () => {
    const hidden = hiddenDrafts(outcome);
    expect(hidden.map((d) => d.text)).toEqual(['Okay.', 'How loud is it?']);
    expect(failureText(hidden[0].failures[0])).toBe('left out “Not yet”');
    expect(failureText(hidden[1].failures[0])).toBe('added a question you didn’t ask');
  });
});

describe('plainReason', () => {
  const fetchError = (status: string) =>
    Object.assign(new Error(`AI: Error fetching from https://firebasevertexai.googleapis.com/v1beta/models/x:generateContent: ${status}`), {
      code: 'fetch-error',
    });

  it('names a quota error as busy, not as a network failure', () => {
    expect(plainReason(fetchError('[429 ] You exceeded your current quota'))).toMatch(/busy/);
  });

  it('names App Check failures before the generic fetch case', () => {
    expect(plainReason(fetchError('[403 ] App Check token is invalid'))).toMatch(/App Check/);
  });

  it('falls back to a network failure for other fetch errors', () => {
    expect(plainReason(fetchError('[503 ] Service Unavailable'))).toBe('the network request failed');
  });
});
