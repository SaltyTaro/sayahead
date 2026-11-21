// Runs the shared vectors in shared/eval/guard-cases.json. The Swift package runs the same file.
import { describe, expect, it } from 'vitest';
import tilesJson from '@shared/core-tiles.json';
import configJson from '@shared/guard-config.json';
import casesJson from '@shared/eval/guard-cases.json';
import boardJson from '@shared/sample/sample-board.json';
import { allTiles, type ChosenItem, type CoreTileSet, type GuardConfig, type VisitBoard } from './models';
import { MeaningGuard } from './guard';
import { templateSentence } from './template';
import { composePrompt } from './prompt';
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
      const chosen = toChosen(c.chosen as Record<string, string>[]);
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

  it('renders the compose prompt', () => {
    const notYet = allTiles(tiles).find((t) => t.id === 'not-yet')!;
    const prompt = composePrompt(
      'Visit: {{visitTitle}}\nThey tapped, in order: {{tiles}}\nThey also typed: {{typed}}\n',
      'Dental',
      [{ type: 'core', tile: notYet }, { type: 'term', text: '3D scan' }],
      ' ',
    );
    expect(prompt).toBe('Visit: Dental\nThey tapped, in order: [Not yet] [3D scan]\nThey also typed: (nothing)\n');
  });
});
