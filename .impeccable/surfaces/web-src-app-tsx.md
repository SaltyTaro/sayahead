---
version: 1
slug: "web-src-app-tsx"
primary_target: "web/src/App.tsx"
related_targets: ["web/src"]
---

## Scope

The SayAhead web app (Chrome desktop first, responsive down to phone width). It has three areas:
Home, Prepare (import, build, review, share) and Room (compose, say, show, log and recap).
Visitor mode: **Operate**.

## Audience, job, proof

- **Who:** an adult who speaks through text-to-speech.
- **Job:**
  - The night before, they prepare one clinic visit from the clinic's PDF.
  - In the room, they answer staff in a few taps, under time pressure, possibly offline, with
    noise and glare around them.
- **Judges:** they open the hosted link cold and must reach the sample visit within seconds.
- **Proof on screen:**
  - where every AI call ran (on-device or cloud) and how long it took;
  - drafts the meaning guard hid, with the rule each one broke;
  - the tiles-only sentence, always available;
  - page links back to the handout.

## Constraints

- WCAG 2.2 AA, with AAA text contrast in the room.
- Targets at least 48 px tall.
- Full keyboard and switch use. The focus ring is never hidden under the sticky band.
- Reduced motion is honoured, and the layout holds at 200% zoom.
- The app works offline once loaded.
- Inference: `ONLY_IN_CLOUD` for the board, `PREFER_ON_DEVICE` for composing, `ONLY_ON_DEVICE`
  for the recap.

## Memorable moment

The yellow sign band re-signs as the visit moves:
1. what staff just said;
2. your chosen sentence at monumental size;
3. Show mode, where the band becomes the whole screen.

## Unresolved

- Hind is the face. Switch to Atkinson Hyperlegible Next only if Hind fails legibility at room
  and Show sizes.

## Direction contract

THESIS: The room screen is an airport sign system, not a health app. One sticky yellow band always
says what you can do now: Stop, Wait, and the current decision point. Refuses: the white-and-blue
rounded-card clinic app, and the children's symbol grid.

OWN-WORLD:
- **Colour:** sign yellow `#FFCC00` only for the band, the selected state, Show text, and the one primary action per screen (wayfinding: follow the yellow into the room). Status insets are white on the black top bar. Sign
  black `#111111` insets carry white Phosphor-fill pictograms. A calm `#F1F1EE` ground with
  white panels. Square corners (2 px at most).
- **Type:** Hind, sentence case, tabular numerals for times and codes.

STORY: A stranded moment ("We can do the 3D scan now") becomes your answer. You tap Not yet ·
3D scan · Noise, get guarded drafts labelled on-device with their time, and speak or show one.

FIRST VIEWPORT:
- **Top:** a 56 px black bar with the visit title, AI status and What I said.
- **Band:** a 96 px yellow band with Stop and Wait insets on the left and "Type my own words" on
  the right.
- **Left pane (640 px):** the black "Staff said" plate, the message row, Speak as is and Draft,
  then the drafts.
- **Right pane:** the board.

FORM: challenger *Terminal Yellow* (`wayfinding-cartography-signage-terminal-yellow-wayfinding`),
which the user chose over the assigned #6 and the pick #1. My own list held the same idea at #3.
seed:37b67a968acb3613

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the
verdict, DESIGN.md, and every shipping raster carrying its provenance
