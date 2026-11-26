// The 12-message benchmark (shared/eval/benchmark.json): how many taps SayAhead needs to get a clinic
// message across, against typing the same sentence. Pure functions; timed runs live in trials.ts.
import benchmarkJson from '@shared/eval/benchmark.json';
import type { ChosenItem, VisitBoard } from '../core/models';
import { sum } from '../lib/stats';
import { chosenItemFor, coreTile, resources } from '../resources';

export interface BenchMessage {
  id: string;
  staffSaid: string;
  /** The sentence the person would type in a type-to-speak app. */
  want: string;
  /** The same meaning as tiles: core tile ids, board questions or board terms. */
  tiles: string[];
}

export const benchmark = benchmarkJson as unknown as { visitTitle: string; messages: BenchMessage[] };

export function benchMessage(id: string): BenchMessage | undefined {
  return benchmark.messages.find((m) => m.id === id);
}

export const messageNumber = (m: BenchMessage) => benchmark.messages.indexOf(m) + 1;

/** Tiles, then Draft, pick a draft, and Speak. */
export const fewestTaps = (m: BenchMessage) => m.tiles.length + 3;

/** Every character of the sentence, then Speak. No word prediction. */
export const typingKeys = (m: BenchMessage) => [...m.want].length + 1;

/** All 12 messages: fewest SayAhead taps and typing keystrokes, and how many fewer taps that is. */
export const totals = (() => {
  const taps = sum(benchmark.messages.map(fewestTaps));
  const keys = sum(benchmark.messages.map(typingKeys));
  return { taps, keys, percentFewer: Math.round((1 - taps / keys) * 100) };
})();

export const chosenFor = (m: BenchMessage, board: VisitBoard = resources.sampleBoard): ChosenItem[] =>
  m.tiles.map((t) => chosenItemFor(t, board));

/** The tile's label as the board shows it. */
export function tileLabel(raw: string): string {
  return coreTile(raw)?.label ?? raw;
}

/**
 * True when a benchmark tile can be tapped on the board in the room: a core tile from the board
 * sections (Stop and Wait live in the band and speak at once, so they are not tiles), or a topic
 * label, word or question of the visit.
 */
export function tappable(raw: string, board: VisitBoard = resources.sampleBoard): boolean {
  const { responses, feelings, questions } = resources.tiles;
  if ([...responses, ...feelings, ...questions].some((t) => t.id === raw)) return true;
  return board.topics.some((t) => t.label === raw || t.words.includes(raw) || t.questions.includes(raw));
}
