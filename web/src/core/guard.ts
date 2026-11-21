// The meaning guard (docs/GUARD.md). Mirrors ios/Core/Sources/SayAheadCore/MeaningGuard.swift.
import type { ChosenItem, CoreTileSet, GuardConfig } from './models';
import { contentTokens, has, looksLikeQuestion, normalize, sentenceCount, tokenMatches, wordCount } from './textMatch';

export type GuardRule =
  | 'keeps-tile'
  | 'keeps-typed'
  | 'asks-question'
  | 'no-added-refusal'
  | 'no-added-feeling'
  | 'no-added-question'
  | 'length';

export interface GuardFailure {
  rule: GuardRule;
  /** The tile involved, shown under "Why not?". */
  tile?: string;
}

export interface GuardResult {
  pass: boolean;
  failures: GuardFailure[];
}

export class MeaningGuard {
  private readonly stopwords: Set<string>;
  private readonly questionWords: Set<string>;

  constructor(
    readonly config: GuardConfig,
    readonly tiles: CoreTileSet,
  ) {
    this.stopwords = new Set(config.stopwords);
    this.questionWords = new Set(config.questionWords);
  }

  check(chosen: ChosenItem[], typed: string, draft: string): GuardResult {
    const text = normalize(draft);
    const typedNorm = normalize(typed);
    const failures: GuardFailure[] = [];

    // 1. keeps-tile
    for (const item of chosen) {
      if (item.type === 'core') {
        const ok = item.tile.mustInclude.every((group) => group.some((alt) => has(text, alt)));
        if (!ok) failures.push({ rule: 'keeps-tile', tile: item.tile.label });
      } else if (item.type === 'term') {
        const tokens = contentTokens(item.text, this.stopwords);
        const ok = tokens.length === 0 || tokens.some((t) => tokenMatches(t, text));
        if (!ok) failures.push({ rule: 'keeps-tile', tile: item.text });
      } else if (!this.covers(text, item.text)) {
        failures.push({ rule: 'keeps-tile', tile: item.text });
      }
    }

    // 2. keeps-typed
    if (!this.covers(text, typed)) failures.push({ rule: 'keeps-typed' });

    // 3. asks-question
    const wantsQuestion =
      chosen.some((i) => (i.type === 'core' ? i.tile.kind === 'question' : i.type === 'question')) ||
      looksLikeQuestion(typed, this.questionWords);
    if (wantsQuestion && !draft.includes('?')) failures.push({ rule: 'asks-question' });

    // 3b. no-added-question: nobody chose a question, so the draft must not ask one.
    if (!wantsQuestion && draft.includes('?')) failures.push({ rule: 'no-added-question' });

    // 4. no-added-refusal
    const refusalChosen =
      chosen.some((i) =>
        i.type === 'core'
          ? i.tile.polarity === 'negative' || this.hasNegation(normalize(`${i.tile.label} | ${i.tile.say}`))
          : this.hasNegation(normalize(i.text)),
      ) || this.hasNegation(typedNorm);
    if (!refusalChosen && this.hasNegation(text)) failures.push({ rule: 'no-added-refusal' });

    // 5. no-added-feeling
    const chosenIds = new Set(chosen.flatMap((i) => (i.type === 'core' ? [i.tile.id] : [])));
    const allowed = normalize([...chosen.flatMap(sourceTexts), typed].join(' | '));
    for (const feeling of this.tiles.feelings) {
      if (chosenIds.has(feeling.id)) continue;
      const added = (feeling.flagIfUnchosen ?? []).some((w) => has(text, w) && !has(allowed, w));
      if (added) failures.push({ rule: 'no-added-feeling', tile: feeling.label });
    }

    // 6. length
    if (wordCount(draft) > this.config.maxWords || sentenceCount(draft) > this.config.maxSentences) {
      failures.push({ rule: 'length' });
    }

    return { pass: failures.length === 0, failures };
  }

  private hasNegation(normalized: string): boolean {
    return this.config.negations.some((n) => has(normalized, n));
  }

  private covers(text: string, phrase: string): boolean {
    const tokens = contentTokens(phrase, this.stopwords);
    if (tokens.length === 0) return true;
    const needed = Math.ceil(tokens.length * this.config.phraseCoverage);
    return tokens.filter((t) => tokenMatches(t, text)).length >= needed;
  }
}

/** Everything a chosen item already says: label, say and mustInclude for core tiles, the text for board items. */
function sourceTexts(item: ChosenItem): string[] {
  return item.type === 'core'
    ? [item.tile.label, item.tile.say, ...item.tile.mustInclude.flat()]
    : [item.text];
}
