# SayAhead web app: design brief and build plan

Written 2026-11-26. This replaces the M2–M5 dates in [PLAN.md](PLAN.md). The deadline is fixed:
**Mon 2026-11-30, 2:00 PM PT** (Tue Dec 1, 03:30 IST).

## Decisions made on 2026-11-26

- **Who prepares:** the person does it themselves, the night before, on a laptop. The copy speaks
  to them.
- **PDF import on both platforms:** Chrome and iOS can each turn a clinic PDF into a board. The
  share code becomes a convenience, so it can be cut if time runs short.
- **The Chrome app gets the full room flow:** tiles, drafts on Gemini Nano with cloud fallback,
  Speak and Show, the visit log, and the on-device-only recap. A sample handout is preloaded so a
  judge can try it in 30 seconds.
- **Visual direction: Terminal Yellow,** the airport sign-band world. It was chosen on the
  impeccable decision page over Fridge Door (the roll), Highlighted Handout, and the clean
  health-app standard. The chosen sketch is `.impeccable/mocks/decision/challenger-wayfinding.html`,
  local only because `mocks/` is git-ignored.
- **Tooling:** design work uses impeccable, ui-ux-pro-max, accessibility (WCAG 2.2) and
  review-animations. GSD skills are not used. Product truth lives in [PRODUCT.md](../PRODUCT.md).

## Design brief

1. **Job and audience.**
   - *Who:* an adult who speaks through text-to-speech.
   - *Night before:* they prepare one clinic visit in desktop Chrome. They have time and a network.
   - *In the room:* they answer staff in a few taps. They are under time pressure, maybe offline,
     with noise and glare around them.
   - *Also:* judges open the hosted link cold.
   - *Mode:* Operate. Familiar controls, and the world shows only through type, palette, density
     and one signature move.

2. **Outcome and proof.**
   - *Success:* a faithful sentence spoken within seconds, refusals intact, and Stop and Wait
     never waiting on AI.
   - *Proof on screen:* where each AI call ran and how long it took; drafts hidden by the meaning
     guard, with the reason; the tiles-only sentence always offered; page links back to the
     clinic's own handout.

3. **Selected direction: Terminal Yellow.**
   - *Thesis:* the room screen is a sign system. One band always says what you can do right now,
     readable across the room.
   - *What it refuses:* the clinical white-and-blue rounded-card health app, and the children's
     symbol-grid AAC board.
   - *Signature move:* the **sign band re-signs at each decision point**. The sticky yellow band
     always holds Stop and Wait, and it changes its message as the visit moves:
     1. Staff said "We can do the 3D scan now."
     2. Then your chosen sentence, at monumental size, ready to speak.
     3. Then Show mode, where the band takes the whole screen: yellow on black, as the iPhone's
        Show mode already does.
   - *Raises carried from the round,* as product disciplines:
     - Prepare and Room are two hard sides. No prep controls appear in the room.
     - One type family carries everything.
     - Every state reads without colour.
     - A chosen sentence owns the screen, with its actions in one row.
     - A hidden draft shows the rule it broke as struck text.

4. **Scope and boundaries.**
   - *In scope:* a production web app with three areas: Home, Prepare (import, build, review,
     share) and Room (compose, say, show, log, recap). It is hosted on Firebase Hosting.
   - *Untouched:* the shared contract in `shared/`, the meaning-guard rules, and the iOS look,
     which keeps native SwiftUI conventions.
   - *Anti-goals:*
     - Yellow floods. Yellow means "act here" or "selected", never decoration.
     - Alarm red as a theme.
     - Cute AAC pictures.
     - Sparkle "AI magic" iconography.
     - Motion on tile taps.

5. **States and ranges.**

   | Item | Range |
   |---|---|
   | Board topics | 3–8, each with 1–5 words and 1–3 questions |
   | You may hear | 0–6 phrases |
   | Message | 0–8 tiles plus typed text |
   | Drafts | 0–3 passing, 0–3 hidden, plus the tiles-only sentence |
   | Visit log | 0–100 entries |

   States to cover:
   - **On-device:** available, downloadable, downloading (%), unavailable.
   - **Network:** offline, or online on a cold cloud call (about 12 s; show the wait honestly).
   - **Board build:** reading, failed with a retry, done.
   - **Guard:** every draft hidden.
   - **Speech:** no voice available.
   - **Show mode:** flipped.
   - **Share code:** expired or wrong.

6. **Interaction and layout.**
   - *Desktop, 1024 px and up:* a 56 px top bar (visit title, AI status, What I said), a 96 px
     sticky sign band, a 640 px composer pane on the left and the board on the right.
   - *Below 1024 px:* one column. The band stays on top and the message dock pins to the bottom.
   - *Composer:* tiles are toggle buttons. Tapping one appends it to the message in order. The
     same tiles carry a black inset pictogram for each kind (answer, feeling, question, visit
     word), so kind is never colour alone.

7. **Constraints and open decisions.**
   - *Hard constraints:*
     - WCAG 2.2 AA everywhere and AAA text contrast in the room.
     - Targets at least 48 px tall.
     - Full keyboard and switch use, with a visible focus ring that the sticky band never covers.
     - `prefers-reduced-motion` honoured.
     - Holds at 200% zoom.
     - Works offline once loaded.
     - English only.
   - *Open:* Hind versus Atkinson Hyperlegible Next. The sketch used Hind; switch only if Hind
     fails legibility at the Show and room sizes.

## Design system (tokens to build first)

| Token | Value | Use |
|---|---|---|
| `--sign` | `#FFCC00` | Sign band, selected tiles, Show-mode text. Nothing else. |
| `--ink` | `#111111` | Text, pictogram insets, primary buttons |
| `--frame` | `#1A1A1A` | Top bar, Show-mode ground |
| `--ground` | `#F1F1EE` | Page ground (calm, low glare) |
| `--panel` | `#FFFFFF` | Composer pane, topic panels, tiles |
| `--line` | `#CFCFCA` | Tile and panel borders (3:1 against the ground) |
| `--muted` | `#5B5B5B` | Secondary text (about 6:1 on the ground) |

**Type.** Hind 400/500/600/700, self-hosted with `@fontsource/hind` so it works offline. The
scale is fixed rem at a 1.2 ratio: 15 · 18 · 21 · 24 · 30 · 40 · 64. Show mode fits its text to
the screen. Numbers use tabular figures (latency, times, the share code).

**Pictograms.** Phosphor *fill* icons (MIT), white on black inset squares:

| Icon | Meaning |
|---|---|
| hand-palm | Stop |
| pause | Wait |
| ear | You may hear |
| check-circle | Answers |
| heartbeat | Feelings and needs |
| question | Questions |
| file-text | Page link |
| cpu | On-device |
| cloud | Cloud |

No emoji.

**Motion** (review-animations standards):
- *Tile taps:* no animation. They happen 100+ times a visit. Press feedback only:
  `scale(.97)`, 120 ms.
- *Band re-sign:* the View Transitions API with a crossfade and an 8 px slide over 180 ms,
  `cubic-bezier(.23,1,.32,1)`.
- *Show mode:* enters in 250 ms.
- *Rules:* CSS transitions only, no keyframes, no `transition: all`. Hover effects only under
  `(hover:hover) and (pointer:fine)`. Reduced motion turns every transition into an instant swap.

**Honest risk and mitigations.** Yellow and black read as "caution". Against that:
- Yellow is held to the band and selection.
- The ground is a calm off-white.
- Copy is plain and warm.
- The red-and-amber state palette is never used for decoration.

## Screens

| Route | Side | What it is for | AI |
|---|---|---|---|
| `/` | Home | Your visits. The sample visit is first, with "Try the sample visit" and "Prepare a new visit". An AI-on-this-device status card offers a download button. | none |
| `/prepare` | Prepare | Pick a PDF (file input, with drag and drop as an extra) or "Use the sample handout". Then a build screen shows the pages being read in the cloud and the time taken. | `ONLY_IN_CLOUD` |
| `/visit/:id/review` | Prepare | Edit the title, topics, words, questions and "You may hear". A side panel shows the handout page (`<embed src=blob#page=N>`). Save, then "Send to my phone": a 6-character code at gate-number scale, valid 48 h. | none |
| `/visit/:id/room` | Room | Sign band, message, Speak as is or Draft, drafts with source and latency, hidden drafts with the reason, the board. | `PREFER_ON_DEVICE` |
| `/visit/:id/say` | Room | The chosen sentence owns the screen: edit it, then Speak or Show. | none |
| `/visit/:id/show` | Room | Fullscreen yellow on black, Flip (180°), Done. Wake Lock keeps the screen on. | none |
| `/visit/:id/log` | Room | What I said, as a departures-board list (time · text · how · where it ran), plus the recap. | `ONLY_ON_DEVICE` (shows the plain log when on-device is unavailable) |

## Architecture

```
web/src/
  core/        (exists) guard, template, prompt, text matching, models, plus tests
  firebase.ts  initializeApp, App Check (debug provider on localhost, reCAPTCHA Enterprise in prod), getAI
  ai/
    models.ts   one model instance per mode: board (ONLY_IN_CLOUD + responseJsonSchema = board.schema.json),
                compose (PREFER_ON_DEVICE), recap (ONLY_ON_DEVICE + promptOptions.responseConstraint)
    composer.ts port of ios/Sources/AI/Composer.swift: prompt, plain lines, guard, one repair, source + ms
    board.ts    PDF (base64 inlineData application/pdf) to VisitBoard, validated against the schema
    recap.ts    log to { asked, declined, followUps }
    device.ts   availability(), initializeDeviceModel(progress) after a user gesture
  data/        visits and handout PDFs in IndexedDB, visit log on this device only
  share/       anonymous Auth + Firestore shares/{code} {board, expiresAt}, get-only rules, TTL policy
  speech.ts    speechSynthesis, preferring a voice with localService (works offline)
  ui/          tokens.css, SignBand, Tile, MessageRow, DraftList, ShowMode, pictograms
  routes/      Home, Prepare, Review, Room, Say, Show, Log
```

- The source badge comes from `response.inferenceSource` (`on_device` / `in_cloud`), with timing
  from `performance.now()`.
- Prompts and JSON load from `@shared` (`?raw` for `.txt`).
- Offline reloads use the PWA via `vite-plugin-pwa`, which precaches the app shell, fonts and
  `shared/`.

## Schedule

Claude writes the code. You test on devices and do the console steps.

| Day | Web (Claude) | iOS (Claude, CI) | You |
|---|---|---|---|
| **Thu 26** | W0 foundations: tokens, fonts, pictograms, app shell and routes, Firebase + App Check, storage, speech. **Spikes S1–S3.** | | Run the spikes in Chrome |
| **Fri 27** | W1 room: sign band, tiles, composer port, drafts and hidden reasons, Say, Show, log | I1: PDF import with the document picker, cloud board using the shared prompt and schema, saved boards, room on the imported board | **Re-sideload** (the free signing from Nov 21 expires about Nov 28). Test I1 on the iPhone. |
| **Sat 28** | W2 prepare: Home, import, cloud build, review and edit with the page panel, save, share code | I2: enter a code to receive a board (Firestore + anonymous Auth) | Console: Firestore, Anonymous Auth, reCAPTCHA Enterprise key for App Check, TTL policy |
| **Sun 29 AM** | W3 depth: on-device-only recap, on-device status and download, PWA offline, deploy to Hosting | I3: on-device-only recap | Test the full flow on both platforms |
| **Sun 29 PM** | Review pass: impeccable `audit` then `polish`, the accessibility skill (Lighthouse + axe + keyboard), review-animations, `impeccable detect`, then one fix batch | Final build, **re-sideload** | Record the video in the evening |
| **Mon 30** | README, architecture diagram, Devpost text (humanizer pass) | | Edit the video and upload it to YouTube early. Make the repo public (check secrets and that the LICENSE shows in About). **Submit by about 10 AM PT** with buffer. |

### Spikes on day one (each one changes the plan if it fails)

- **S1:** in Chrome on the laptop with the network off, does a `PREFER_ON_DEVICE` call still
  answer on Gemini Nano, or does App Check or Auth block it? iOS passed this. The web hasn't been
  tested.
- **S2:** does Gemini Nano become available on Chrome 157 (the "Gemma 4 for Built-in AI" flag),
  and how long does `initializeDeviceModel` take?
- **S3:** a 4-page PDF to `gemini-3.5-flash-lite` with `responseJsonSchema`: is the board good, and
  how long does it take? If it's weak, try `gemini-3.5-flash` for this one call only.

### Cut order if time runs out (first to go first)

1. The share code (both apps can import PDFs anyway).
2. iOS board editing (the imported board shows read-only).
3. The iOS recap (the web recap covers `ONLY_ON_DEVICE`).
4. The PWA offline reload (an open Chrome tab keeps working offline).

Never cut:
- the room flow on either platform;
- the cloud board build;
- the meaning guard;
- one working recap.

## Definition of done (web)

- A judge with no Gemini Nano opens the hosted URL, taps "Try the sample visit", and gets
  guarded drafts from the cloud labelled *cloud · 1.9 s*.
- With Nano and the network off, the same flow labels the drafts *on-device*.
- Importing the sample PDF builds a board with page links in the cloud. It can be edited and
  saved.
- Stop, Wait and Speak as typed work with every model unavailable.
- Show mode is fullscreen, can be flipped, and keeps the screen awake.
- The recap runs on-device only and never calls the cloud.
- Lighthouse accessibility is 100. Keyboard-only use works end to end. Reduced motion is
  honoured. The layout holds at 200% zoom. `npm test` and `npm run build` pass in CI.
