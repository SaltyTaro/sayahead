import { describe, expect, it } from 'vitest';
import { benchmark, chosenFor, fewestTaps, tappable, typingKeys } from './benchmark';
import { median } from '../lib/stats';
import { resources } from '../resources';

describe('benchmark', () => {
  it('has 12 messages with unique ids', () => {
    expect(benchmark.messages).toHaveLength(12);
    expect(new Set(benchmark.messages.map((m) => m.id)).size).toBe(12);
  });

  it('uses only tiles a person can tap on the sample board', () => {
    for (const m of benchmark.messages) {
      for (const t of m.tiles) expect(tappable(t), `${m.id}: ${t}`).toBe(true);
    }
  });

  it('has a typed sentence the meaning guard accepts for its tiles', () => {
    // The benchmark compares like with like: what the person would type must carry every tile.
    for (const m of benchmark.messages) {
      const result = resources.meaningGuard.check(chosenFor(m), '', m.want);
      expect(result.failures.map((f) => f.rule), `${m.id}: ${m.want}`).toEqual([]);
    }
  });

  it('counts taps and keystrokes', () => {
    const m01 = benchmark.messages[0];
    expect(fewestTaps(m01)).toBe(m01.tiles.length + 3);
    expect(typingKeys(m01)).toBe([...m01.want].length + 1);
    for (const m of benchmark.messages) expect(fewestTaps(m)).toBeLessThan(typingKeys(m));
  });

  it('does not treat Stop or Wait as board tiles', () => {
    expect(tappable('stop')).toBe(false);
    expect(tappable('wait')).toBe(false);
    expect(tappable('not-yet')).toBe(true);
    expect(tappable(resources.sampleBoard.topics[0].questions[0])).toBe(true);
  });
});

describe('median', () => {
  it('handles odd, even and empty input', () => {
    expect(median([3, 1, 2])).toBe(2);
    expect(median([4, 1, 3, 2])).toBe(2.5);
    expect(median([])).toBe(0);
  });
});
