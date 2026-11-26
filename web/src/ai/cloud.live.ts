// Live checks against Firebase AI Logic in the cloud. Not part of `npm test`; run with
// `npm run test:live` (needs web/.env.local). They print timings for docs/MEASUREMENTS.md.
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { buildBoard } from './board';
import { compose, passingDrafts } from './composer';
import { chosenItemFor, resources } from '../resources';

const pdfPath = fileURLToPath(new URL('../../../shared/sample/clinic-handout.pdf', import.meta.url));

describe('cloud (live)', () => {
  it('builds a board from the sample handout', async () => {
    const pdf = new Blob([readFileSync(pdfPath)], { type: 'application/pdf' });
    const built = await buildBoard(pdf);
    console.log(`board: ${built.millis} ms on ${built.model}`);
    console.log(JSON.stringify(built.board, null, 2));
    expect(built.board.topics.length).toBeGreaterThanOrEqual(3);
    expect(built.board.topics.every((t) => t.pages.every((p) => p >= 1 && p <= 4))).toBe(true);
  }, 120_000);

  it('composes guarded drafts in the cloud', async () => {
    for (const probe of resources.probe.cases.slice(0, 6)) {
      const chosen = probe.tiles.map((t) => chosenItemFor(t));
      const outcome = await compose(
        { visitTitle: resources.probe.visitTitle, heard: '', chosen, typed: probe.typed },
        'only-in-cloud',
      );
      const passing = passingDrafts(outcome).map((d) => d.text);
      console.log(`${probe.id} ${outcome.source} ${outcome.millis} ms repaired=${Boolean(outcome.firstAttempt)} | ${passing.join(' | ') || `(none) ${outcome.error ?? ''}`}`);
      expect(outcome.source).toBe('cloud');
    }
  }, 180_000);
});
