---
version: 1
slug: "ios-sources-app-contentview-swift"
primary_target: "ios/Sources/App/ContentView.swift"
related_targets: ["ios/Sources","ios/Resources"]
---

## Scope

The SayAhead iPhone app (SwiftUI, iOS 26+, iPhone only): Home and Settings, Prepare (PDF import, cloud build, review), code entry, the room (band, composer, drafts, board), Say and Show, the visit log and recap, Diagnostics inside Settings. Visitor mode: **Operate**. The demo opens on this room.

## Decisions (user, 2026-11-29)

- **Bar:** App Store quality.
- **Devices:** iPhone only (iPad turned off).
- **Diagnostics:** moves into Settings.
- **Type:** SF Pro for interface text. Hind only for the sign band words (Stop and Wait) and Show mode.
- **Code review:** swiftui-pro reviews the Swift.

## Direction contract

THESIS: The same airport sign system as the web, spoken in iOS. A yellow sign band pinned above the room always offers Stop and Wait. Under it, a black info strip re-signs: what staff said, drafting, what you said. It refuses the stock SwiftUI look of blue tint, rounded grey cards and a rainbow of tile colours.

OWN-WORLD:
- **Colour:** sign yellow #FFCC00 is used only for the band, selected tiles, Show text, the departures readouts and the one primary action per screen. Ink is the tint by day and sign yellow by night.
- **Pictograms:** black square insets carry white SF Symbols.
- **Surfaces:** warm ground #F1F1EE, white panels, square 2-pt corners, no shadows.
- **Dark mode:** the band stays yellow.

STORY: "We can do the 3D scan now" sits on the strip. The person taps Not yet · 3D scan · Noise and hits the yellow Draft. A departures readout says "On this iPhone · 0.9 s" above numbered drafts, and they speak or show one.

FIRST VIEWPORT:
- **Bars:** the inline nav bar with the visit title and More; under it the yellow band (Stop | Wait | keyboard); under that the black strip.
- **Composer:** the message chips, own-words field, Speak as is, yellow Draft and Clear.
- **Board:** scrolls below, with black-inset section titles and square tiles.

FORM: established world, Terminal Yellow (`wayfinding-cartography-signage-terminal-yellow-wayfinding`), extended to a native surface whose structure Apple's guidelines govern. seed: none (pinned)
- **World:** "should we also implement the terminal yellow color scheme to the app" and "make the app good enough to launch in apple store".
- **First-surface experience (2026-11-29):** asked whether the iPhone room keeps the web room's layout (the yellow band, Stop | Wait, and the black "Staff said" strip pinned at the top, the tiles and the Draft button under them, the board scrolling below), the user answered "Keep it".

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
