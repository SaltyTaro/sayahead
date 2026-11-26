// Tiles -> sentence drafts. A port of ios/Sources/AI/Composer.swift:
// one model call, the meaning guard on every draft, and one repair attempt that names exactly
// what was dropped. The model-free template sentence is always part of the outcome.
import type { GenerativeModel } from 'firebase/ai';
import type { GuardFailure } from '../core/guard';
import type { ChosenItem } from '../core/models';
import { composePrompt, problemsFrom, repairPrompt } from '../core/prompt';
import { templateSentence } from '../core/template';
import { resources } from '../resources';
import { errorDetail } from './errors';
import { LINES_SUFFIX, parseLines } from './lines';
import { CLOUD_MODEL, composeModel, type Route } from './models';

export interface ComposeRequest {
  visitTitle: string;
  heard: string;
  chosen: ChosenItem[];
  typed: string;
}

export interface DraftResult {
  text: string;
  pass: boolean;
  failures: GuardFailure[];
}

export type Source = 'on-device' | 'cloud';

export interface ComposeOutcome {
  /** Drafts from the last attempt. */
  drafts: DraftResult[];
  /** Drafts from the first attempt, kept when a repair attempt followed. */
  firstAttempt?: DraftResult[];
  source: Source | 'error';
  model: string;
  millis: number;
  error?: string;
  /** Set when the on-device call failed and the cloud answered instead. */
  fallback?: string;
  /** The model-free sentence built from the tiles. Always available. */
  template: string;
}

export function passingDrafts(outcome: ComposeOutcome): DraftResult[] {
  const seen = new Set<string>();
  return outcome.drafts.filter((d) => d.pass && !seen.has(d.text.toLowerCase()) && seen.add(d.text.toLowerCase()));
}

export function hiddenDrafts(outcome: ComposeOutcome): DraftResult[] {
  return [...(outcome.firstAttempt ?? []), ...outcome.drafts.filter((d) => !d.pass)];
}

interface Attempt {
  drafts: DraftResult[];
  failures: GuardFailure[];
  source: Source;
  fallback?: string;
}

/** The whole instruction set travels in the prompt: Chrome's on-device path drops systemInstruction. */
export function fullPrompt(request: string): string {
  return `${resources.composeInstructions.trim()}\n${LINES_SUFFIX}\n\n${request}`;
}

async function call(model: GenerativeModel, prompt: string): Promise<{ text: string; source: Source }> {
  const result = await model.generateContent(prompt);
  const source: Source = result.response.inferenceSource === 'on_device' ? 'on-device' : 'cloud';
  return { text: result.response.text(), source };
}

async function attempt(prompt: string, request: ComposeRequest, route: Route): Promise<Attempt> {
  let answer: { text: string; source: Source };
  let fallback: string | undefined;
  try {
    answer = await call(composeModel(route), fullPrompt(prompt));
  } catch (error) {
    // The JS SDK only falls back when the on-device model is unavailable, not when it fails.
    // Match the iOS hybrid model: any on-device failure in prefer mode goes to the cloud.
    if (route !== 'prefer-on-device' || (typeof navigator !== 'undefined' && !navigator.onLine)) throw error;
    fallback = errorDetail(error);
    answer = await call(composeModel('only-in-cloud'), fullPrompt(prompt));
  }
  const failures: GuardFailure[] = [];
  const drafts = parseLines(answer.text).map((text) => {
    const result = resources.meaningGuard.check(request.chosen, request.typed, text);
    failures.push(...result.failures);
    return { text, pass: result.pass, failures: result.failures };
  });
  return { drafts, failures, source: answer.source, fallback };
}

export async function compose(
  request: ComposeRequest,
  route: Route = 'prefer-on-device',
  options: { allowRepair?: boolean } = {},
): Promise<ComposeOutcome> {
  const allowRepair = options.allowRepair ?? true;
  const start = performance.now();
  const elapsed = () => Math.round(performance.now() - start);
  const template = templateSentence(request.chosen, request.typed);
  const prompt = composePrompt(resources.composePrompt, request.visitTitle, request.chosen, request.typed, request.heard);

  let first: Attempt;
  try {
    first = await attempt(prompt, request, route);
  } catch (error) {
    return { drafts: [], source: 'error', model: '', millis: elapsed(), error: errorDetail(error), template };
  }
  const modelName = (a: Attempt) => (a.source === 'on-device' ? 'Gemini Nano' : CLOUD_MODEL);

  if (!allowRepair || first.drafts.length === 0 || first.drafts.some((d) => d.pass)) {
    return { drafts: first.drafts, source: first.source, model: modelName(first), millis: elapsed(), fallback: first.fallback, template };
  }

  const repair = repairPrompt(resources.composeRepair, prompt, problemsFrom(first.failures));
  try {
    const second = await attempt(repair, request, route);
    return {
      drafts: second.drafts,
      firstAttempt: first.drafts,
      source: second.source,
      model: modelName(second),
      millis: elapsed(),
      fallback: second.fallback ?? first.fallback,
      template,
    };
  } catch {
    return { drafts: first.drafts, source: first.source, model: modelName(first), millis: elapsed(), fallback: first.fallback, template };
  }
}

/** What a hidden draft did wrong, in the person's terms. */
export function failureText(f: GuardFailure): string {
  switch (f.rule) {
    case 'keeps-tile':
      return `left out “${f.tile ?? 'a tile'}”`;
    case 'keeps-typed':
      return 'changed your typed words';
    case 'asks-question':
      return 'didn’t ask your question';
    case 'no-added-refusal':
      return 'added a refusal you didn’t choose';
    case 'no-added-feeling':
      return `added “${f.tile ?? 'a feeling'}”, which you didn’t choose`;
    case 'no-added-question':
      return 'added a question you didn’t ask';
    case 'length':
      return 'was too long';
  }
}
