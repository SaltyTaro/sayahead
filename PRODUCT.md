# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

The iPhone app (`ios/`, SwiftUI) is a second surface with its own surface brief.

## Users

The primary users are literate adults who speak through text-to-speech some or all of the time.
That includes autistic adults who are sometimes non-speaking, and people with ALS/MND, cerebral
palsy or post-stroke dysarthria. SayAhead is not designed for symbol-only AAC users or for people
with aphasia.

The person does both jobs themselves (confirmed 2026-11-26). The night before, they use a laptop
in Chrome to import the clinic's handout and check the visit board it produces. In the room, they
use their phone (the iOS app) or the laptop (the web app) to tap a few tiles and speak or show a
sentence while the staff wait.

Clinic staff are in the room but are not users. They hear the spoken sentence or read it on the
screen in Show mode.

## Product Purpose

SayAhead helps the person say their own thing when a clinic visit goes off script.

Before the visit, Gemini in the cloud turns the clinic handout (a PDF) into a small visit board:
the topics, words and question starters this visit is likely to need, plus phrases staff may say.
Each topic links to the page it came from.

In the room, the app works offline. The person taps a few tiles, for example *Not yet · 3D scan ·
Noise*. The on-device model drafts *"I'm not ready for the scan yet. How loud will it be?"*, and
the person edits it, speaks it, or shows it in large text.

Success means the person says what they mean in a few taps and a few seconds, every refusal they
tapped survives, and Stop or Wait never waits on AI.

## Positioning

The model only phrases what the person chose. A deterministic meaning guard checks every draft
against the tapped tiles and hides any draft that drops a tile, flips a refusal, or adds a feeling
or question. The model-free "tiles only" sentence is always offered beside the drafts.

The board comes from this visit's own document, with page links, rather than from a generic phrase
list.

Hybrid inference is chosen per feature. Building the board is cloud only, composing prefers
on-device and works offline, and the visit recap is on-device only and never leaves the device.

Every AI result shows where it ran (on-device or cloud) and how long it took.

## Operating Context

The night before, the person is on desktop Chrome with a network connection. The clinic PDF
arrives by email or through a patient portal, and the person has time.

In the room, the person is under time pressure, often stressed, with sensory load (noise, bright
light) and sometimes motor fatigue. The device may be offline. In Show mode the screen gets turned
toward the staff.

For the handoff to the phone, the person shares a board with a 6-character code. The board is
stored in Firestore under anonymous Auth and expires after 48 hours. It holds only the handout
vocabulary, never the visit log.

Hackathon judges evaluate the app by opening the hosted URL in desktop Chrome, often without Gemini
Nano enabled, so on-device calls fall back to the cloud. They need to try the app within seconds,
so a sample handout is preloaded. Most judges see only the 3-minute video.

## Capabilities and Constraints

Inference mode by feature:

| Feature | Inference mode |
|---|---|
| Board from PDF | `ONLY_IN_CLOUD` |
| Compose from tiles | `PREFER_ON_DEVICE` |
| Visit recap | `ONLY_ON_DEVICE`. Shows the plain log when on-device isn't available. |
| Stop, Wait, Speak as typed, core tiles | No model |

All inference goes through Firebase AI Logic. The web app uses JS SDK 13.4, with Gemini Nano
through the Chrome Prompt API on-device and `gemini-3.5-flash-lite` in the cloud. App Check is on.
Speech uses the system voice: `speechSynthesis` on the web and `AVSpeechSynthesizer` on iOS.

The app must never generate medical information, answer medical questions, or speak for the person
without their confirmation.

Both apps share one contract in `shared/`: `core-tiles.json`, `board.schema.json`, the prompts,
`guard-config.json` and the guard test vectors. The meaning guard and the tiles-only template are
implemented twice, in Swift and TypeScript, and both are tested against the same vectors.

Both the web app and the iOS app import PDFs and build boards (decided 2026-11-26). The iOS app is
a sibling SwiftUI surface. It keeps Apple's native conventions and carries the same Terminal Yellow
world. DESIGN.md covers both, with an iPhone section.

Latency measured on an iPhone 16 (2026-11-21):

| Call | Latency |
|---|---|
| On-device | 1.0 to 2.4 s |
| Warm cloud | 1.7 to 2.4 s |
| Cold cloud | 12.5 s |

The pitch is offline use, privacy and cost rather than speed.

The app is English only. The hard deadline is 2026-11-30, 2:00 PM PT.

## Brand Commitments

- Name: SayAhead.
- Tagline in use: "Say your own thing when the visit goes off script."
- Voice (inferred from existing copy, still to be confirmed): plain, adult and calm, with no hype.
  The copy addresses the person directly.

## Evidence on Hand

- `shared/sample/` has a fictional clinic handout (HTML source and a 4-page PDF) for a dental
  check-up and 3D scan, and `sample-board.json`.
- `docs/MEASUREMENTS.md` has the offline test, latency figures, and the guardrail probe. The probe
  saw 0 refusals in 80 on-device calls. The small model sometimes drops items, and the guard
  caught each one. It did let through two drafts that added a question, and those gaps led to the
  `no-added-question` rule.

There are no user testimonials, no testing with AAC users, no clinic partners and no usage numbers,
so never fabricate any of them.

## Product Principles

1. Communication never waits on AI. Stop, Wait and Speak as typed are always one tap away and use
   no model.
2. The person's meaning beats fluency. A draft that loses what they chose is hidden, and the
   faithful tiles-only sentence is always there.
3. Be honest about the machine. Every AI result says where it ran and how long it took.
4. Private by default. What the person said stays on their device. Only handout vocabulary is ever
   shared.
5. Treat the person as an adult communicator. That rules out baby talk. The app never speaks on
   their behalf without confirmation and never decides for them.

## Accessibility & Inclusion

These needs come from the audience above and still need confirming with real users.

- WCAG 2.2 AA is the floor, and in-room text meets AAA contrast.
- Targets are large (at least 44 px, room tiles larger), nothing needs a drag, and there are no
  time limits.
- Everything works by keyboard and by switch, with a visible focus ring. Many AAC users drive a
  computer with switches or a keyboard.
- Every control is named for screen readers, and spoken output is announced.
- Reduced motion is honoured, and visual noise is kept low.
- Layouts hold at 200% text scaling.
