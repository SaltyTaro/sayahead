// Mirrors Composer.parseLines in ios/Sources/AI/Composer.swift.
export const LINES_SUFFIX = 'Reply with exactly 3 lines, one draft per line. No numbering, no quotes, nothing else.';

/**
 * Splits a plain-text reply into drafts, dropping numbering, bullets, wrapping quotes and any
 * "Drafts:" header the model echoes back.
 */
export function parseLines(text: string): string[] {
  const out: string[] = [];
  for (const raw of text.split(/\r?\n/)) {
    let line = raw.trim();
    if (!line || line.toLowerCase().startsWith('drafts')) continue;
    line = line.replace(/^(\d+[.):]|[-*•])\s*/, '');
    line = line.replace(/^["“”']+|["“”']+$/g, '').trim();
    if (line) out.push(line);
    if (out.length === 3) break;
  }
  return out;
}
