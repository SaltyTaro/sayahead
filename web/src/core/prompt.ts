// Renders the shared prompt templates. Mirrors ios/Core/Sources/SayAheadCore/PromptBuilder.swift.
import type { GuardFailure } from './guard';
import { displayOf, type ChosenItem } from './models';

export function render(template: string, values: Record<string, string>): string {
  let out = template;
  for (const [key, value] of Object.entries(values)) out = out.split(`{{${key}}}`).join(value);
  return out;
}

/** What kind of item this is, in the words the prompt examples use. */
export function hintFor(item: ChosenItem): string {
  if (item.type === 'term') return 'thing at this visit';
  if (item.type === 'question') return 'question';
  const tile = item.tile;
  if (tile.polarity === 'negative') return 'refusal';
  if (tile.kind === 'feeling') return 'feeling or need';
  if (tile.kind === 'question') return 'question';
  return 'answer';
}

export function itemList(chosen: ChosenItem[]): string {
  if (!chosen.length) return '(nothing)';
  return chosen.map((c, i) => `${i + 1}. ${displayOf(c)} (${hintFor(c)})`).join('\n');
}

export function composePrompt(
  template: string,
  visitTitle: string,
  chosen: ChosenItem[],
  typed: string,
  heard = '',
): string {
  const t = typed.trim();
  const h = heard.trim();
  return render(template, {
    visitTitle: visitTitle || '(not set)',
    heard: h ? `"${h}"` : '(nothing)',
    items: itemList(chosen),
    typed: t || '(nothing)',
  });
}

export function repairPrompt(template: string, request: string, problems: string[]): string {
  return render(template, { request: request.trim(), problems: problems.join('; ') });
}

/** Plain-language problems from guard failures, deduplicated, in order. */
export function problemsFrom(failures: GuardFailure[]): string[] {
  const out: string[] = [];
  for (const f of failures) {
    let text: string;
    switch (f.rule) {
      case 'keeps-tile':
        text = `they left out "${f.tile ?? 'an item'}"`;
        break;
      case 'keeps-typed':
        text = 'they changed the typed words';
        break;
      case 'asks-question':
        text = 'it must be a question';
        break;
      case 'no-added-refusal':
        text = 'they added a refusal nobody chose';
        break;
      case 'no-added-feeling':
        text = `they added the feeling "${f.tile ?? ''}"`;
        break;
      case 'no-added-question':
        text = 'they asked a question nobody chose';
        break;
      case 'length':
        text = 'they were too long';
        break;
    }
    if (!out.includes(text)) out.push(text);
  }
  return out;
}
