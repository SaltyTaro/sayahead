# The meaning guard

A small on-device model rewrites what the person tapped. The guard is a deterministic check that
each draft still says what the person chose, and nothing they didn't choose. It runs on every draft
from every model, on-device or cloud. A draft that fails is hidden from the main choices and can be
seen under "Why not?". If every draft fails, the app offers the **template sentence** built from
the tiles alone, so the person always has something faithful to speak.

Both apps implement the same rules from `shared/guard-config.json`. The same vectors in
`shared/eval/guard-cases.json` test both.

## Inputs

- `chosen`: the tiles in order. Each one is one of:
  - a **core tile** from `core-tiles.json`, with `kind`, `say`, `mustInclude` and optional `polarity` and `flagIfUnchosen`;
  - a **board term**: a topic label or topic word from the visit board;
  - a **board question**: a topic question from the visit board.
- `typed`: free text the person typed, which may be empty.
- `draft`: one candidate sentence.

## Text matching

- **Normalise** both texts. Lowercase them, map `’` and `‘` to `'`, and collapse whitespace.
- **Phrase match** (`has(text, alt)`):
  - If `alt` starts with `n't`, it is a plain substring match, so contractions like "isn't" and
    "don't" match.
  - Otherwise it matches on word boundaries, where a boundary is the start or end of the text or
    any character that is not `a-z0-9`. An apostrophe counts as part of a word only between two
    letters or digits, so "can" doesn't match inside "can't", but a quoted 'scan' still matches
    "scan".
- **Content tokens** of a phrase: split it on characters that are not `a-z0-9'`, drop the
  stopwords, and keep tokens of length ≥ 2.
- **Token match**: token `t` matches if the draft contains, as a whole word, `t` or one of its
  simple inflections: `t+s`, `t+es`, `t+ed`, `t+d`, `t+ing`, and `t` with a final `e` swapped for
  `ing`. It works backwards too: a trailing `s` dropped, and `-ing` (on tokens of 6+ characters) or
  `-ed` (on tokens of 5+ characters) removed, with or without a final `e` added back. So "polish"
  matches "polished", and "Numbing" matches "numb".

## Rules (a draft passes only if every rule passes)

1. **keeps-tile.** Each rule depends on the kind of tile:
   - **Core tile:** for every group in `mustInclude`, at least one alternative phrase-matches the
     draft.
   - **Board term:** at least one of its content tokens matches.
   - **Board question:** at least `phraseCoverage` (50%) of its content tokens match, rounded up.
2. **keeps-typed.** At least `phraseCoverage` of the typed text's content tokens match, rounded up.
   The rule is skipped when the typed text has no content tokens.
3. **asks-question.** If any chosen tile is a core `question` or a board question, or the typed text
   reads as a question, the draft must contain `?`. Typed text reads as a question if it ends with
   `?` or its first word is in `questionWords`.
3b. **no-added-question.** If none of the triggers in rule 3 apply, the draft must not contain `?`.
   This catches "I don't understand + referral" becoming "Can I get a referral?", and an invented
   "Do I need to see a doctor?". To ask about noise, the person taps a question such as the board's
   "How loud is the scan?".
4. **no-added-refusal.** This rule applies only when no chosen tile has `polarity: "negative"`,
   and no chosen tile's `say` or label, nor the typed text, contains a negation from `negations`.
   In that case the draft must not contain a negation either. This catches the model turning
   "Another way?" into "I don't want the removal".
5. **no-added-feeling.** For every core feeling tile that was **not** chosen, none of its
   `flagIfUnchosen` words may appear in the draft. The exception is a word that already appears in
   a chosen tile (its label, `say` or `mustInclude`) or in the typed text.
6. **length.** At most `maxWords` words and `maxSentences` sentences. Sentences are counted by
   runs of `.`, `!` or `?`. A final fragment with no terminal punctuation counts as one sentence.

The result is `{ pass, failures: [{ rule, tile? }] }`.

## The template sentence (used when the model fails or isn't available)

The template joins each chosen tile's text, in order:

- A core tile uses its `say`. A board term uses its label with a capital letter and a period. A
  board question uses its text as written.
- A `say` with no final punctuation, such as "Can I", absorbs the next item and ends with `?`.
  For example, *Can I* + *water spray* gives "Can I water spray?". It reads like telegraphic
  AAC, which is fine for a fallback.
- The typed text is added last, with its first letter capitalised and a final `.` if it has no
  terminal punctuation.

The template is also what **Speak tiles** says when the person wants no AI at all.
