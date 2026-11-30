# Fonts

`Hind-Bold.ttf` and `Hind-SemiBold.ttf` are Hind 2.001 by the Indian Type Foundry, from
github.com/google/fonts (`ofl/hind`). They are licensed under the SIL Open Font License 1.1
(`Hind-OFL.txt`), which declares no Reserved Font Name.

On 2026-11-29 the vertical metrics were tightened for Latin display text. The `hhea` and `OS/2`
typo and win ascent are now 860, the descent is 260, and the line gap is 0. The original line box
is 1.6 em (ascent 1055, descent 546) so that Devanagari marks fit. iOS can't reduce a custom
font's line height, so with the original metrics the lines of multi-line text in Show mode stood
far apart. The glyph outlines are unchanged.

The app uses these fonts only for English display text.
