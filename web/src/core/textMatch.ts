// Text helpers for the meaning guard (docs/GUARD.md). Mirrors ios/Core/Sources/SayAheadCore/TextMatch.swift.

export function normalize(text: string): string {
  return text
    .toLowerCase()
    .replace(/[’‘]/g, "'")
    .split(/\s+/)
    .filter(Boolean)
    .join(' ');
}

function isAlnum(c: string | undefined): boolean {
  return c !== undefined && /^[a-z0-9]$/.test(c);
}

/** Word character at a position. An apostrophe only counts inside a word, as in "it's". */
function isWordCharAt(chars: string[], i: number): boolean {
  const c = chars[i];
  if (c !== "'") return isAlnum(c);
  return isAlnum(chars[i - 1]) && isAlnum(chars[i + 1]);
}

/** True if `alt` occurs in already-normalised `text` on word boundaries ("n't…" is a substring match). */
export function has(text: string, alt: string): boolean {
  const needle = normalize(alt);
  if (!needle) return false;
  if (needle.startsWith("n't")) return text.includes(needle);
  const hay = Array.from(text);
  const pat = Array.from(needle);
  for (let start = 0; start + pat.length <= hay.length; start++) {
    let same = true;
    for (let k = 0; k < pat.length; k++) {
      if (hay[start + k] !== pat[k]) {
        same = false;
        break;
      }
    }
    if (!same) continue;
    const end = start + pat.length;
    const beforeOK = start === 0 || !isWordCharAt(hay, start - 1);
    const afterOK = end === hay.length || !isWordCharAt(hay, end);
    if (beforeOK && afterOK) return true;
  }
  return false;
}

/** Splits on anything that isn't a-z, 0-9 or an apostrophe, and trims stray apostrophes. */
export function words(text: string): string[] {
  return normalize(text)
    .split(/[^a-z0-9']+/)
    .map((w) => w.replace(/^'+|'+$/g, ''))
    .filter(Boolean);
}

export function contentTokens(text: string, stopwords: Set<string>): string[] {
  const seen = new Set<string>();
  const out: string[] = [];
  for (const token of words(text)) {
    if (token.length < 2 || stopwords.has(token) || seen.has(token)) continue;
    seen.add(token);
    out.push(token);
  }
  return out;
}

export function tokenForms(token: string): Set<string> {
  const forms = new Set([token, token + 's', token + 'es', token + 'ed', token + 'd', token + 'ing']);
  if (token.endsWith('e')) forms.add(token.slice(0, -1) + 'ing');
  if (token.endsWith('s') && token.length > 2) forms.add(token.slice(0, -1));
  if (token.endsWith('ing') && token.length >= 6) {
    const base = token.slice(0, -3);
    forms.add(base);
    forms.add(base + 'e');
  }
  if (token.endsWith('ed') && token.length >= 5) {
    const base = token.slice(0, -2);
    forms.add(base);
    forms.add(base + 'e');
  }
  return forms;
}

/** True if `token`, or a simple inflection of it (plural, -ed, -ing), is a whole word of `text`. */
export function tokenMatches(token: string, text: string): boolean {
  for (const f of tokenForms(token)) if (has(text, f)) return true;
  return false;
}

/** Typed text reads as a question if it ends with '?' or starts with a question word. */
export function looksLikeQuestion(text: string, questionWords: Set<string>): boolean {
  const t = text.trim();
  if (!t) return false;
  if (t.endsWith('?')) return true;
  const first = words(t)[0];
  return first !== undefined && questionWords.has(first);
}

export function sentenceCount(text: string): number {
  let count = 0;
  let inTerminator = false;
  let sawContent = false;
  for (const c of text) {
    if (c === '.' || c === '!' || c === '?') {
      if (!inTerminator && sawContent) count++;
      inTerminator = true;
      sawContent = false;
    } else {
      inTerminator = false;
      if (!/\s/.test(c)) sawContent = true;
    }
  }
  if (sawContent) count++;
  return count;
}

export function wordCount(text: string): number {
  return text.split(/\s+/).filter(Boolean).length;
}
