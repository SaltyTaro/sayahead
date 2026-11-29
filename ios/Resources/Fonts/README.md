# Fonts

`Hind-Bold.ttf` and `Hind-SemiBold.ttf` are Hind 2.001 by the Indian Type Foundry, from
github.com/google/fonts (`ofl/hind`). They are licensed under the SIL Open Font License 1.1
(`Hind-OFL.txt`), which declares no Reserved Font Name.

**Modification (2026-11-29):** the vertical metrics are tightened for Latin display text.
- **Values:** `hhea` and `OS/2` typo and win ascent are 860, descent is 260, and the line gap is 0.
- **Why:** the original line box is 1.6 em (ascent 1055, descent 546) to fit Devanagari marks. On
  iOS a custom font's line height can't be reduced, so multi-line display text in Show mode stood
  far apart.
- **What didn't change:** the glyph outlines.

The app uses these fonts only for English display text.
