# SayAhead build plan

This is the working plan for the #BuildHybridAI 2026 entry. The deadline is **Mon 2026-11-30,
2:00 PM PT** (Tue Dec 1, 03:30 IST). The repo was private while the app was built and went public
for judging.

## The product in one paragraph

SayAhead helps adults who speak through text-to-speech say their own thing when a clinic visit
goes off script. Before the visit, the person imports the clinic's handout (a PDF). Gemini in the
cloud turns it into a small visit board: the words and question starters this visit is likely to
need, each linked to the page it came from. In the room, the phone can be fully offline. The
person taps a few tiles, for example *Not yet · 3D scan · Noise*. The on-device model drafts
*"I'm not ready for the scan yet. How loud will it be?"*, and the person edits it, speaks it, or
shows it in large text. A refusal the person tapped is never lost in the rewrite. *Wait*, *Stop*
and *Speak as typed* work with no model at all.

SayAhead is for literate adults who use AAC or text-to-speech some or all of the time. That
includes autistic adults who are sometimes non-speaking, and people with ALS/MND, cerebral palsy or
post-stroke dysarthria. It is not designed for symbol-only AAC users or for aphasia.

We never generate medical information, answer medical questions, or speak for the person without
their confirmation. The model only phrases what the person chose to say.

## Why hybrid, feature by feature

| Feature | Inference mode | Why this mode |
|---|---|---|
| Board from a clinic PDF | `ONLY_IN_CLOUD` | On-device models can't read PDFs, and the handout is long. It happens before the visit, when there is a network. |
| Compose a sentence from tiles | `PREFER_ON_DEVICE` | It runs in the room, so it has to work offline and keep what the person says private. Devices without Apple Intelligence or Gemini Nano fall back to Gemini in the cloud. |
| Visit recap from the local log | `ONLY_ON_DEVICE` | The log of what was said in a clinic is the most sensitive data in the app. If on-device isn't available, the app shows the plain log instead of using the cloud. |
| Wait / Stop / Speak as typed / core tiles | no model | Communication must never wait on AI. |

These are the three modes Firebase's guidance asks us to show, each with a reason a judge can
check in the demo. The UI shows where every AI result came from (on-device or cloud) and how long
it took.

In measurements on the iPhone 16 on 2026-11-21, warm cloud calls took 1.7 to 2.4 s and on-device
calls took 1.0 to 2.4 s. Speed is not the selling point; offline use, privacy and cost are.

## Platforms

- iOS is the primary platform: SwiftUI, iOS 26+ and Firebase iOS SDK 12.19.3 (the `HybridModel`
  API was removed in 13.0.0). On-device inference uses Apple Foundation Models, and speech uses the
  system `AVSpeechSynthesizer`, with Personal Voice when the person has set one up. The app is built
  in GitHub Actions on the `xcode-27` runner (no Mac) and sideloaded with Sideloadly.
- The web app targets Chrome on desktop and is built with TypeScript, React and Vite, using the
  Firebase JS SDK 13.x. On-device inference uses Gemini Nano through the Chrome Prompt API, and
  speech uses `speechSynthesis`. It is hosted on Firebase Hosting. The flow is to prepare the board
  on a laptop and use it on the phone, and the composer also works on the laptop.
- To sync from web to phone, the person shares a board with a 6-character code. The board goes
  into Firestore and expires after 48 hours. There is no sign-in: App Check and the rules (create
  once, read by exact code, no listing, no updates) protect it. It holds only the handout
  vocabulary, never the visit log.

## Repository layout

```
shared/        single source of truth used by both apps
  board.schema.json      VisitBoard JSON schema
  core-tiles.json        model-free tiles (Wait, Stop, No, Not yet, ...)
  prompts/               prompt templates, bundled into iOS and imported by web
  eval/                  guard test vectors, guardrail probe phrases, 12-message benchmark
  sample/                original fictional clinic handout (HTML source and PDF)
ios/           XcodeGen project.yml, SwiftUI app
  Core/                  SayAheadCore Swift package: pure logic, tested with `swift test` on Linux CI
web/           Vite + React + TypeScript app
docs/          plan, architecture, measurement log
```

The meaning guard and the template fallback are implemented twice, in Swift and TypeScript, and
both versions are tested against the same vectors in `shared/eval/guard-cases.json`.

## Milestones

| When | Milestone | Done means |
|---|---|---|
| **Fri Nov 21** | M0 Groundwork | Private repo and CI green. Firebase iOS and web apps registered. Shared contract written. First iOS build carries the **guardrail probe** (clinic phrases through the on-device model). |
| Sat Nov 22 to Sun Nov 23 | M1 iOS room flow | Core tiles, bundled sample board, composer, meaning guard, TTS, Show mode, source badge. Verified on the iPhone in airplane mode. |
| Sun Nov 23 to Mon Nov 24 | M2 iOS prepare flow | PDF import, cloud board generation, review and edit, page links, persistence. |
| Mon Nov 24 to Wed Nov 26 | M3 Web | Same prepare and room flows in Chrome with Gemini Nano. Share code over Firestore. Hosted. |
| Wed Nov 26 to Thu Nov 27 | M4 Depth | On-device-only visit recap, visit log, benchmark mode (taps and time for 12 messages), polish. **Re-sideload by Nov 27** (free-ID signing expires). |
| Fri Nov 28 to Sun Nov 29 | M5 Ship | README, architecture diagram, demo script, recording, Devpost text. |
| **Mon Nov 30 AM** | Submit | Repo public, video on YouTube early (processing takes hours), submit well before 2 PM PT. |

### Status on 2026-11-26

- M0 to M2 are done. The iOS room and prepare flows are built, and the IPA from CI run 45789544432
  is waiting to be sideloaded.
- M3 Web is done except for hosting. The room, prepare, review, share code, log, recap, diagnostics
  and the PWA are built, and axe reports 0 violations. Hosting was deployed later, on Nov 29.
- M4 is done. Both platforms have the visit log and the on-device-only recap. The web app also has
  the 12-message benchmark at `/benchmark` (`shared/eval/benchmark.json`), and every log entry
  records taps and time.
- Still open: Gemini Nano timings in desktop Chrome, the re-sideload before Nov 27, App Check
  enforcement, the Hosting deploy, and M5 (video, Devpost).
- A risk turned up: the free tier rate-limits the cloud model (HTTP 429 after about 50 calls in two
  minutes). See the risk table.

## Demo shape (3 minutes, only the first 3 are judged)

1. 0:00 to 0:30: the person is at the dentist with the phone in airplane mode. The dentist says
   "We can do the 3D scan now." The person taps *Not yet · 3D scan · Noise*, gets an on-device
   draft in about 1 s, and speaks it. The badge reads *on-device*.
2. 0:30 to 1:15: rewind to the night before. The person imports the clinic PDF in Chrome and the
   cloud builds the board with page links. They review it and share it to the phone with a code.
3. 1:15 to 2:15 shows depth: Stop and Wait with no model, refusal preservation, Show mode, and the
   on-device recap. A cloud fallback runs on a device without an on-device model.
4. 2:15 to 3:00 covers the measured result (taps and seconds compared with type-to-speak), the
   hybrid table, and who it is for.

## Rules checklist (from a 2026-11-20 snapshot of the Devpost rules)

- All AI inference goes through Firebase AI Logic. No other model APIs. System text-to-speech
  isn't a model API.
- App Check is on. Debug tokens are fine for submission. Never commit tokens, keys or
  `GoogleService-Info.plist`.
- Public repo with an Apache-2.0 LICENSE that shows in the About panel, a README with run
  instructions and the value proposition, and Firebase AI Logic actually called at runtime.
- Video up to 3 minutes on YouTube, in English, with no third-party logos or trademarks. The
  sample clinic is fictional and written by us.
- No PII, production keys or confidential data in the repo, the form or the testing notes.

## Risks and what we do about each

| Risk | Status | Mitigation |
|---|---|---|
| App Check blocks on-device calls when offline | Low, from reading the SDK: on-device sessions never touch App Check | Airplane-mode retest with Wi-Fi off |
| Apple's guardrails refuse ordinary clinic phrases ("Stop, it hurts") | **Unknown** | Guardrail probe in the first build. If a refusal makes hybrid fall back to the cloud (it does on any primary error), the badge shows it, and offline we use the template fallback |
| A hybrid session with history sticks to the model that answered | Known from the SDK source | One fresh session per compose request |
| Private-repo CI minutes for macOS | Unknown rate | Path filters, manual dispatch, check usage after the first build. Codemagic free tier is the backup |
| Free-ID signing expires about Nov 27 | Known | Re-sideload on Nov 27, before recording |
| Gemini Nano not ready in a judge's Chrome | Expected | Hybrid falls back to the cloud, and the web app explains how to enable on-device |
| Scope creep | Ongoing | Every milestone ends in something demoable. M4 is cut first if time runs short |
| Cloud quota during judging (billing is off, so the free tier applies) | **Seen on 2026-11-26:** 429 after about 50 calls in 2 minutes | The person sees "the cloud model is busy right now" and the tiles-only sentence. Billing (Blaze) could be turned on for the judging window |
