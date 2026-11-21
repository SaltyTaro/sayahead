// Renders the shared prompt templates. Mirrors ios/Core/Sources/SayAheadCore/PromptBuilder.swift.
import { displayOf, type ChosenItem } from './models';

export function render(template: string, values: Record<string, string>): string {
  let out = template;
  for (const [key, value] of Object.entries(values)) out = out.split(`{{${key}}}`).join(value);
  return out;
}

export function composePrompt(template: string, visitTitle: string, chosen: ChosenItem[], typed: string): string {
  const tiles = chosen.length ? chosen.map((c) => `[${displayOf(c)}]`).join(' ') : '(nothing)';
  const t = typed.trim();
  return render(template, {
    visitTitle: visitTitle || '(not set)',
    tiles,
    typed: t || '(nothing)',
  });
}
