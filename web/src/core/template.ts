// The model-free template sentence (docs/GUARD.md). Mirrors ios/Core/Sources/SayAheadCore/Template.swift.
import type { ChosenItem } from './models';

const endsWithTerminal = (t: string) => /[.!?]$/.test(t.trim());
const stripTerminal = (t: string) => t.trim().replace(/[.!?]+$/, '');
const sentenceCase = (t: string) => (t ? t[0].toUpperCase() + t.slice(1) : t);

export function templateSentence(chosen: ChosenItem[], typed: string): string {
  const parts: string[] = [];
  let pendingStem: string | null = null;

  // `piece` is the item as its own sentence; `raw` is how it reads after a stem like "Can I".
  const emit = (piece: string, raw: string) => {
    if (pendingStem !== null) {
      parts.push(`${pendingStem} ${stripTerminal(raw)}?`);
      pendingStem = null;
    } else {
      parts.push(piece);
    }
  };

  for (const item of chosen) {
    if (item.type === 'core') {
      const say = item.tile.say;
      if (endsWithTerminal(say)) emit(say, say);
      else if (pendingStem === null) pendingStem = say;
      else emit(say, say);
    } else if (item.type === 'term') {
      emit(sentenceCase(item.text) + '.', item.text);
    } else {
      emit(item.text, item.text);
    }
  }

  const trimmed = typed.trim();
  if (trimmed) {
    let line = sentenceCase(trimmed);
    if (!endsWithTerminal(line)) line += '.';
    emit(line, trimmed);
  }
  if (pendingStem !== null) parts.push(`${pendingStem}?`);
  return parts.join(' ');
}
