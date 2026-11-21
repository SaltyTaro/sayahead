// Runs the shared vectors in shared/eval/guard-cases.json. The Swift package runs the same file.
import { describe, expect, it } from 'vitest';
import tilesJson from '@shared/core-tiles.json';
import configJson from '@shared/guard-config.json';
import casesJson from '@shared/eval/guard-cases.json';
import boardJson from '@shared/sample/sample-board.json';
import { allTiles, type ChosenItem, type CoreTileSet, type GuardConfig, type VisitBoard } from './models';
import { MeaningGuard } from './guard';
import { templateSentence } from './template';
import { composePrompt, problemsFrom, repairPrompt } from './prompt';
import composeTemplate from '@shared/prompts/compose.prompt.txt?raw';
import repairTemplate from '@shared/prompts/compose.repair.txt?raw';
import { has, normalize, sentenceCount } from './textMatch';

const tiles = tilesJson as unknown as CoreTileSet;
const guard = new MeaningGuard(configJson as GuardConfig, tiles);

function toChosen(raw: Record<string, string>[]): ChosenItem[] {
  return raw.map((entry) => {
    if (entry.core) {
      const tile = allTiles(tiles).find((t) => t.id === entry.core);
      if (!tile) throw new Error(`unknown core tile ${entry.core}`);
      return { type: 'core', tile };
    }
    if (entry.term) return { type: 'term', text: entry.term };
    if (entry.question) return { type: 'question', text: entry.question };
    throw new Error('bad chosen entry');
  });
}

describe('meaning guard: shared vectors', () => {
  for (const c of casesJson.cases) {
    it(`${c.id}: ${c.draft}`, () => {
      const chosen = toChosen(c.chosen as unknown as Record<string, string>[]);
      const result = guard.check(chosen, c.typed, c.draft);
      expect([...new Set(result.failures.map((f) => f.rule))].sort()).toEqual([...c.expectFail].sort());
      if ('template' in c && c.template) expect(templateSentence(chosen, c.typed)).toBe(c.template);
    });
  }
});

describe('contract files', () => {
  it('tiles have unique ids and feelings have flags', () => {
    const ids = allTiles(tiles).map((t) => t.id);
    expect(new Set(ids).size).toBe(ids.length);
    expect(tiles.feelings.every((f) => Array.isArray(f.flagIfUnchosen))).toBe(true);
  });

  it('sample board references real topics', () => {
    const board = boardJson as VisitBoard;
    const ids = new Set(board.topics.map((t) => t.id));
    expect(board.topics.length).toBeGreaterThanOrEqual(3);
    expect(board.youMayHear.every((h) => ids.has(h.topicId))).toBe(true);
  });
});

describe('text matching', () => {
  it('respects word boundaries and apostrophes', () => {
    const t = normalize("It’s NOT ready, 'scan' now");
    expect(has(t, 'not ready')).toBe(true);
    expect(has(t, 'scan')).toBe(true);
    expect(has(t, 'no')).toBe(false);
    expect(has(normalize("I don't know"), "n't")).toBe(true);
    expect(has(normalize("I can't"), 'can')).toBe(false);
    expect(sentenceCount('One. Two! Three?')).toBe(3);
    expect(sentenceCount('One... two')).toBe(2);
  });

  it('renders the compose and repair prompts', () => {
    const tile = (id: string) => allTiles(tiles).find((t) => t.id === id)!;
    const prompt = composePrompt(
      composeTemplate,
      'Dental',
      [{ type: 'core', tile: tile('not-yet') }, { type: 'term', text: '3D scan' }, { type: 'core', tile: tile('noise') }],
      ' ',
      'We can do the 3D scan now.',
    );
    expect(prompt).toBe(
      'Visit: Dental\nStaff just said: "We can do the 3D scan now."\n' +
        'Use ALL of these, in this order:\n1. Not yet (refusal)\n2. 3D scan (thing at this visit)\n' +
        '3. Noise (feeling or need)\nTheir own typed words: (nothing)\nDrafts:\n',
    );
    const problems = problemsFrom([
      { rule: 'keeps-tile', tile: 'Noise' },
      { rule: 'keeps-tile', tile: 'Noise' },
      { rule: 'no-added-question' },
    ]);
    expect(problems).toEqual(['they left out "Noise"', 'they asked a question nobody chose']);
    expect(repairPrompt(repairTemplate, prompt, problems)).toContain(
      'Your last drafts were wrong: they left out "Noise"; they asked a question nobody chose.',
    );
  });
});
