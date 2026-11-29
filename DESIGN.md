---
name: SayAhead
description: Say your own thing when the visit goes off script.
colors:
  sign: "#ffcc00"
  sign-hover: "#f0c000"
  ink: "#111111"
  frame: "#1a1a1a"
  frame-2: "#2e2e2c"
  ground: "#f1f1ee"
  panel: "#ffffff"
  panel-2: "#f7f7f4"
  line: "#cfcfca"
  line-strong: "#8a8a84"
  muted: "#4a4a46"
  ink-hover: "#2b2b29"
  frame-line: "#77776f"
  placeholder: "#63635e"
  on-frame: "#ffffff"
  on-frame-muted: "#cfcfca"
  error: "#a3221b"
  error-ground: "#fbeae8"
typography:
  display: { fontFamily: "Hind, Segoe UI, system-ui, -apple-system, sans-serif", fontSize: "2.5rem", fontWeight: 700, lineHeight: 1.1, letterSpacing: "-0.01em" }
  headline: { fontFamily: "Hind, Segoe UI, system-ui, -apple-system, sans-serif", fontSize: "1.5rem", fontWeight: 700, lineHeight: 1.15 }
  title: { fontFamily: "Hind, Segoe UI, system-ui, -apple-system, sans-serif", fontSize: "1.3125rem", fontWeight: 500, lineHeight: 1.2 }
  body: { fontFamily: "Hind, Segoe UI, system-ui, -apple-system, sans-serif", fontSize: "1.125rem", fontWeight: 400, lineHeight: 1.45 }
  button: { fontFamily: "Hind, Segoe UI, system-ui, -apple-system, sans-serif", fontSize: "1.125rem", fontWeight: 600, lineHeight: 1.1 }
  label: { fontFamily: "Hind, Segoe UI, system-ui, -apple-system, sans-serif", fontSize: "0.9375rem", fontWeight: 600 }
  readout: { fontFamily: "Hind, Segoe UI, system-ui, -apple-system, sans-serif", fontSize: "4rem", fontWeight: 700, lineHeight: 1, fontFeature: "tnum" }
rounded:
  base: "2px"
spacing:
  s-1: "4px"
  s-2: "8px"
  s-3: "12px"
  s-4: "16px"
  s-5: "24px"
  s-6: "32px"
  s-7: "48px"
  s-8: "64px"
  tap: "48px"
components:
  button: { backgroundColor: "{colors.panel}", textColor: "{colors.ink}", typography: "{typography.button}", rounded: "{rounded.base}", padding: "0 24px", height: "48px" }
  button-hover: { backgroundColor: "{colors.panel-2}" }
  button-ink: { backgroundColor: "{colors.ink}", textColor: "{colors.sign}" }
  button-sign: { backgroundColor: "{colors.sign}", textColor: "{colors.ink}" }
  button-sign-hover: { backgroundColor: "{colors.sign-hover}" }
  button-large: { padding: "0 32px", height: "64px" }
  button-quiet: { backgroundColor: "transparent", textColor: "{colors.ink}", padding: "0 12px" }
  button-disabled: { backgroundColor: "{colors.panel-2}", textColor: "{colors.muted}" }
  button-frame: { backgroundColor: "transparent", textColor: "{colors.on-frame}", padding: "0 12px", height: "44px" }
  button-frame-hover: { backgroundColor: "{colors.frame-2}" }
  tile: { backgroundColor: "{colors.panel}", textColor: "{colors.ink}", typography: "{typography.title}", rounded: "{rounded.base}", padding: "6px 16px", height: "48px" }
  tile-selected: { backgroundColor: "{colors.sign}", textColor: "{colors.ink}", padding: "5px 15px" }
  chip: { backgroundColor: "{colors.panel}", textColor: "{colors.ink}", rounded: "{rounded.base}", padding: "0 4px 0 14px", height: "52px" }
  chip-refusal: { backgroundColor: "{colors.ink}", textColor: "{colors.sign}" }
  input: { backgroundColor: "{colors.panel}", textColor: "{colors.ink}", typography: "{typography.body}", rounded: "{rounded.base}", padding: "10px 12px", height: "48px" }
  inset: { backgroundColor: "{colors.ink}", textColor: "{colors.on-frame}", rounded: "{rounded.base}", size: "40px" }
  inset-sign: { backgroundColor: "{colors.sign}", textColor: "{colors.ink}" }
  inset-status: { backgroundColor: "{colors.panel}", textColor: "{colors.ink}", size: "26px" }
  top-bar: { backgroundColor: "{colors.frame}", textColor: "{colors.on-frame}", padding: "0 32px", height: "56px" }
  sign-band: { backgroundColor: "{colors.sign}", textColor: "{colors.ink}", padding: "8px 32px", height: "96px" }
  show: { backgroundColor: "{colors.frame}", textColor: "{colors.sign}" }
  notice: { backgroundColor: "{colors.panel}", textColor: "{colors.ink}", padding: "12px 16px" }
  notice-error: { backgroundColor: "{colors.error-ground}", textColor: "{colors.ink}" }
  log-header: { backgroundColor: "{colors.frame}", textColor: "{colors.on-frame}", typography: "{typography.label}" }
---

# Design System: SayAhead

## Overview

**Creative North Star: "Terminal Yellow"**

SayAhead's web app is an airport sign system, not a health app. A black frame bar names where you are, and under it one sticky yellow band always says what you can do now: Stop, Wait, and the current decision point. Everything below the band is a calm grey ground with white panels, black rules and square corners. Pictograms always sit in black squares, the way they do on a terminal sign panel.

Yellow is wayfinding: follow the yellow to act. It marks the band, the selected state, the one primary action on a screen, and your own words when they go up in Show mode. Everything else stays black, white and grey, so the yellow never has to compete. The system is dense where the person is choosing (the board of tiles) and monumental where they are being read (the band and Show).

The world rejects two things by name: the white-and-blue rounded-card clinic app, and the children's symbol grid. It is built for an adult under time pressure, in glare and noise, possibly offline, often driving the screen by keyboard or switch.

**Key Characteristics:**
- One sticky sign band (Stop, Wait, now) on every room screen, at every width.
- Sign yellow on ink, and ink on sign yellow; nothing in between.
- Flat surfaces, square 2px corners, 2-3px black rules instead of shadows.
- White Phosphor fill pictograms in black square insets.
- One face (Hind), sentence case, tabular numerals for times, codes and counts.

The iPhone app (`ios/`) carries the same world in native SwiftUI terms. See **iPhone (SwiftUI)** at the end.

## Colors

A signage palette: one saturated yellow, a near-black ink and frame, and warm-neutral greys for the ground.

### Primary
- **Sign Yellow** (#ffcc00): the sign band, selected tiles, the one primary action per screen (`Try the sample visit`, `Build`, `Go to room`, the mobile Draft dock), the focus halo, text selection, the share code, the elapsed timer and the log's time column (sign readouts), and the text in Show mode. Ink on yellow is 12.5:1.
- **Pressed Yellow** (#f0c000): hover only, on yellow buttons.

### Neutral
- **Sign Ink** (#111111): text, rules, button borders, pictogram insets, the secondary filled button (`btn-ink`, yellow text on ink).
- **Frame Black** (#1a1a1a): the top bar, the narrow-screen dock, the "Staff said" plate, table headers, the build progress panel, and the Show background. Yellow on frame is 11.5:1.
- **Frame Lift** (#2e2e2c): hover on dark surfaces.
- **Terminal Ground** (#f1f1ee): the page background.
- **Panel White** (#ffffff) and **Panel Tint** (#f7f7f4): panels, buttons and fields; the tint is hover and disabled fill.
- **Hairline** (#cfcfca): 1px list dividers and quiet container borders.
- **Strong Line** (#8a8a84): resting tile and field borders (3.5:1 on white), disabled borders.
- **Muted Ink** (#4a4a46): secondary text, meta, hints (7.8:1 on ground, 8.9:1 on white).
- **On-Frame White** (#ffffff) and **On-Frame Grey** (#cfcfca): text on the black frame.

### Error
- **Signal Red** (#a3221b) on **Error Ground** (#fbeae8): error notices, with the red carried by the inset square, never by a side stripe.

### Named Rules
**The Follow-the-Yellow Rule.** Yellow means "act here", "selected" or "your words". It never decorates, never tints a card, and a screen has at most one yellow button.

**The Black Inset Rule.** Every pictogram is a white Phosphor fill glyph centred in a black square (glyph at 62% of the square). The one inversion is the AI status in the top bar, where the square is white with a black glyph.

## Typography

**Display Font:** Hind 400/500/600/700, self-hosted via `@fontsource/hind` (with Segoe UI, system-ui)
**Body Font:** Hind
**Label/Mono Font:** none; Hind with `tabular-nums`

**Character:** A plain humanist sans with sign-panel proportions. Big weights carry the band and Show; the body stays at 18px so the room is readable at arm's length.

### Hierarchy
- **Display** (700, 2.5rem, 1.1, -0.01em): Stop and Wait in the band, the chosen sentence in the saying band, page h1 (-0.02em, 1.15). Drops to 1.875rem at ≤1023px and 1.5rem at ≤599px in the band.
- **Headline** (700, 1.5rem, 1.15): section and board headings, visit titles. Drafts and message chips also run at 1.5rem (drafts 500/1.3, chips 600/1.1); the band's live sign text runs at 1.5rem/1.2.
- **Title** (500, 1.3125rem, 1.2): tiles, ledes (max 62ch), the typed input, log text.
- **Body** (400, 1.125rem, 1.45): default text. Prose max 62ch.
- **Button** (600, 1.125rem, 1.1): all buttons; large buttons step to 1.3125rem.
- **Label** (600, 0.9375rem): field labels, the AI status, draft tags, result meta, table headers.
- **Readout** (700, 4rem, 1, tabular): the build timer. The share code uses the same weight at clamp(3rem, 7vw, 5.5rem) with 0.06em tracking.
- **Show** (700, fitted 20-480px by binary search, 1.08, -0.01em): your words, as large as the screen allows.

### Named Rules
**The One Face Rule.** Hind only, sentence case only, on the web. Uppercase is reserved for visit share codes, which are typed back by hand. On iPhone, San Francisco carries interface text and Hind is limited to the sign band and Show mode (see iPhone).

**The Tabular Clock Rule.** Times, durations, codes, counts and draft numbers always use tabular numerals.

## Layout

The room is a two-pane grid: a sticky composer (minmax(420px, 640px), white, 3px ink right rule) and the board (fluid). The top bar (56px) and sign band (96px; 80px at ≤1023px, 72px at ≤599px) are sticky; the composer fills the remaining viewport height and scrolls on its own. Board sections stack 32px apart; tiles wrap with 8px gaps; topic cards auto-fill at minmax(360px, 1fr). Say mode spans both panes: the sentence editor plus a 340px action rail.

Other pages sit in a centred column (max 1120px, narrow 860px) with 48px section gaps and 48/32/64px padding. Review pairs the editor with a sticky 440px handout.

Breakpoints: ≤1023px collapses every split to one column, hides the band's sign text (the black "Staff said" plate takes over inside the composer) and adds a fixed black dock at the bottom that keeps Draft reachable. ≤599px hides the top-bar title and the "Type my own words" label (screen readers still get it). A window ≤560px tall unpins the top bar so only the band stays pinned.

Spacing is a 4px-based scale: 4, 8, 12, 16, 24, 32, 48, 64.

### Named Rules
**The Always-One-Tap Rule.** Stop and Wait live in the sticky band on every room screen, at every width, zoom and window height. They never scroll away and never call a model.

**The Unobscured Focus Rule.** `scroll-padding-top` always equals the pinned bars' height plus 16px, so focus never lands under the bar or band.

## Elevation & Depth

None. The system is flat; depth comes from tone (black frame over grey ground over white panel) and from 3px ink rules that separate the bar, band, composer and section heads. The only `box-shadow` in the system is the focus halo.

### Named Rules
**The Flat Sign Rule.** No drop shadows, no blur, no gradients. If something needs to stand apart, give it a frame-black ground or a 3px ink rule.

## Shapes

Square. Every corner is 2px; the mark's corner is its scaled equivalent. Borders come in three weights: 1px hairlines for list dividers, 2px for resting fields, tiles, notices and containers, and 3px ink for structure, primary buttons, chips and selection. The file drop zone uses a 3px dashed ink border and turns solid yellow while a file is over it. A 3px × 56px ink bar divides Stop from Wait.

**The Square Corner Rule.** Radius never exceeds 2px. Roundness reads as the clinic-app this world refuses.

## Components

### Buttons
Signage plates: one shape, three fills.
- **Shape:** square (2px), 3px ink border, 48px tall, 24px side padding, icon at 1.25em.
- **Default:** white with ink text. **Ink:** ink with yellow text, the usual "do it" button. **Sign:** yellow with ink text, the one primary per screen. **Large:** 64px tall, 32px padding.
- **Quiet:** borderless underlined text; hover thickens the underline to 3px.
- **Frame:** on the black bar, 44px, 2px grey border, white text.
- **States:** hover (pointer devices only) lifts to panel tint, frame lift, or pressed yellow; the ink button lifts to a slightly lighter black. Press scales to 0.97 over 120ms ease-out. Disabled drops to panel tint, strong-line border and muted text.

### Tiles
The board's vocabulary: compact, wrapping, adult.
- **Resting:** white, 2px strong-line border, 48px min height, 1.3125rem/500 text, optional leading inset.
- **Selected:** yellow fill, 3px ink border, weight 600, and a bold tick; `aria-pressed="true"`. Selection is never colour alone.
- **Hover:** border darkens to ink. Press scales to 0.97; the selection fill switches instantly, with no transition.

### Message chips
Chosen words in the message row: 52px, 1.5rem/600, 3px ink border, and a trailing remove (×) control. A refusal chip ("Not yet") inverts to yellow on ink.

### Inputs / Fields
- **Style:** white, 2px strong-line border, 48px, 10px 12px padding, 1.125rem; label above in Label style.
- **Focus:** border goes to ink, plus the system focus ring.
- **Codes:** the share-code input is 1.875rem/700, uppercase, 0.12em tracking, tabular.

### Navigation
The top bar is frame black, 56px, with the yellow mark and "SayAhead" wordmark (700, 1.3125rem) or a bold back arrow, a grey visit title that truncates, and the AI status at the end: a white status inset with "On-device AI ready", "Cloud AI" or "Offline". It carries `on-dark`, which inverts the focus ring.

### The Sign Band (signature)
Yellow, 96px, 3px ink bottom rule. Left: Stop and Wait as 64px insets with 2.5rem labels (52px/44px insets on smaller screens). Middle: the live sign, which re-signs at each decision point (staff said, drafting, you said) through a View Transition: the old sign fades out in 120ms, the new one rises 8px and fades in over 180ms, and nothing else on the page moves. While saying, the band grows to 136px and sets your sentence at Display size (up to three lines). Right: "Type my own words".

### Show mode (signature)
The band becomes the whole screen: yellow words on frame black, fitted to the viewport, with white-outlined 56px Flip and Done buttons. Flip rotates the text 180° over 250ms ease-in-out.

### Notices, drafts, tables
- **Notice:** white panel, 2px ink border, leading inset; errors switch to error ground, red border and a red inset. No side stripes.
- **Draft row:** borderless, hairline below, tabular number column, 1.5rem/500; on-device or cloud tag and timing in Label muted. Press scales to 0.99.
- **Log and diagnostics tables:** a departures board, with frame-black header rows, white cells and hairline rows. In the visit log the time column is yellow tabular figures (1.3125rem/700) on frame black.
- **Page link:** a small ink plate with white text pointing back to the handout page.

### Motion and focus
Motion is press feedback and re-signing only, as listed above, plus a 200ms ease-out progress fill. Hover styles apply only under `(hover: hover) and (pointer: fine)`. Under reduced motion every transition is 0ms and the View Transition is skipped. The focus ring is a 3px ink outline (2px offset) with a 7px yellow halo; on dark surfaces it inverts to a yellow outline with an ink halo.

## Do's and Don'ts

### Do:
- **Do** keep Stop and Wait pinned in the yellow band on every room layout.
- **Do** put every pictogram in a black square inset using Phosphor fill weight.
- **Do** show selection with yellow plus a 3px ink border plus a tick, never yellow alone.
- **Do** make every primary control at least 48px tall; keep compact controls in the bar and band at 44px or more.
- **Do** use the 3px ink outline + 7px yellow halo focus ring, inverted on dark, and keep scroll padding clear of the sticky bars.
- **Do** keep room text at AAA contrast (7:1 or better) and use tabular numerals for anything counted or timed.
- **Do** gate hover behind `(hover: hover) and (pointer: fine)` and make reduced motion instant.

### Don't:
- **Don't** use yellow as decoration, a card tint, or on more than one button per screen.
- **Don't** add shadows, gradients, blur or corners rounder than 2px.
- **Don't** drift toward the white-and-blue rounded-card clinic app or the children's symbol grid.
- **Don't** add coloured side stripes to notices or cards; status goes in the inset square.
- **Don't** animate tile selection, or add motion beyond press feedback, hover fills, the progress fill, the band re-sign and the Show flip.
- **Don't** use a second typeface, uppercase headings, or tracking on body text.

## iPhone (SwiftUI)

The iPhone app uses the same Terminal Yellow system. Apple's Human Interface Guidelines govern its
structure; the brand shows through tint, colour, type, pictograms and content.

**Code:** `ios/Sources/Design/` (Theme, Inset, SignBand, InfoStrip, DeparturesReadout,
BoardSectionTitle, SignButtonStyle, SayAheadMark).
**Colours:** `ios/Resources/Assets.xcassets`.

### Colours

| Role | Light | Dark | Use |
|---|---|---|---|
| AccentColor (the tint) | #111111 | #FFCC00 | Back buttons, links, switches. Ink by day, sign yellow by night. |
| Sign / OnSign | #FFCC00 / #111111 | same | Band, room nav bar, Home's sign row (which opens the sample visit), selected tiles, the one primary button, readouts. Always black on yellow. |
| Ink / InkGlyph | #111111 / #FFFFFF | #F2F2EE / #111111 | Inset squares, heavy rules, borders. The square inverts in dark mode. |
| Muted | #4A4A46 | #B0B0AA | Secondary text and placeholders: 7.8:1 or better on Ground and Panel (the room needs AAA) |
| Ground / Panel | #F1F1EE / #FFFFFF | #0C0C0B / #1C1C1A | Page and row surfaces |
| Line / LineStrong | #CFCFCA / #8A8A84 | #3A3A37 / #7A7A74 | Rules and tile borders |
| Frame | #1A1A1A | #242422 | The info strip, departures readouts, draft numbers, refusal chips |

### Type

- **Interface text:** San Francisco text styles with Dynamic Type, including the Home tagline and
  the build timer.
- **Hind Bold:** only in the sign band (Stop and Wait) and Show mode, as the user chose. It scales
  with Dynamic Type via `.custom(_:size:relativeTo:)`.
- **Hind's metrics:** the bundled Hind has Latin display metrics (`ios/Resources/Fonts/README.md`).
- **Numerals:** times, durations, codes and draft numbers use monospaced digits.

### Components

- **Room navigation bar:** a solid sign-yellow bar in light style, so it joins the band in both
  appearances.
- **Sign band:** pinned under the bar on every room layout.
  - Contents: Stop | Wait as black insets with Hind labels, and a 48-pt keyboard button with a
    fixed-size glyph.
  - Layout: `ViewThatFits` drops the insets before anything wraps.
  - Size: Dynamic Type is capped at AX2.
- **Info strip:** black, with a white status inset (as on the web's black bars).
  - It re-signs as the old sign fades and the new one rises 8 pt; Reduce Motion makes it a fade.
  - Order: drafting beats what staff said, which beats what you said.
- **Pinning:** the strip and composer stay pinned only in portrait at non-accessibility sizes.
  Otherwise they scroll with the board.
- **Tiles:**
  - Normal: square, panel fill, 1.5-pt strong line.
  - Selected: yellow, a 3-pt black border and a tick.
- **Message chips:** 3-pt ink border. Refusal chips are Frame with yellow type, a 3-pt yellow border
  and a raised-hand glyph, so they never read by colour alone.
- **Drafts:**
  - A departures readout ("On this iPhone · 1.4 s · checked") sits above numbered cards.
  - A tiles-only card is always offered.
  - Hidden drafts sit in a disclosure, with plain reasons.
- **Buttons:**
  - `SignButtonStyle` comes in three kinds: primary (sign), ink and outline.
  - Size and shape: 48 pt minimum, 2-pt corners.
  - Press: 97% over 120 ms, instant with Reduce Motion.
- **Home:** a plain, square, ruled list on Ground.
  - The first row is the sign and the way in. Home's yellow row carries the app's mark and the
    tagline in SF, and tapping it opens the sample visit (the web's yellow "Try the sample visit").
  - Visit and action rows carry inset pictograms.
- **Show:** black screen with Hind Bold in sign yellow, fitted to the screen. Flip rotates 180°
  (instant with Reduce Motion), and the screen stays awake.
- **Settings, the log, the board editor and Diagnostics:** native grouped lists and forms on Ground.
  These are settings-shaped content, where the platform's grouped style belongs.
- **Haptics:** a medium impact when something is spoken, and success when drafts are ready, for a
  person who may not hear the speaker.

### Rules

- **Native first:**
  - Navigation stacks, sheets, swipe actions, pickers, sliders and `ContentUnavailableView` stay
    system components.
  - SF Symbols replace Phosphor on iOS.
- **One yellow action per screen:** Draft, Speak, Build my board, Open board.
- **Dark mode is first-class.** The band and Show stay yellow on black.
- **Rasters:**
  - App icon: the mark on sign yellow, with a dark variant (a yellow bubble on #111111).
  - LaunchMark: the mark on a transparent ground, for the yellow launch screen.
  - Provenance: all are rendered from the web mark (`web/public/favicon.svg`) with headless
    Chrome. In the app, `SayAheadMark` draws the same geometry natively.
