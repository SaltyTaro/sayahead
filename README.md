# SayAhead

**Say your own thing when the visit goes off script.**

SayAhead is a communication app for adults who speak through text-to-speech, for example autistic
adults who are sometimes non-speaking, or people with ALS/MND, cerebral palsy or post-stroke
dysarthria.

**The night before a clinic visit,** Gemini in the cloud turns the clinic's handout (a PDF) into a
small visit board: the words and questions this visit is likely to need, each linked to its page.

**In the room, it works fully offline.** You tap a few tiles, for example *Not yet · 3D scan ·
Noise*. The on-device model drafts what you mean, and you speak it or show it in large text.

- A refusal you tapped is never lost in the rewrite.
- *Stop*, *Wait* and *Speak as is* work with no AI at all.

Built for the #BuildHybridAI 2026 hackathon with **Firebase AI Logic hybrid inference** on
**Chrome** (Gemini Nano) and **iOS** (Apple Foundation Models).

## How it uses hybrid inference

Each feature has its own model instance and inference mode:

| Feature | Mode | Why |
|---|---|---|
| Board from the clinic's PDF | `ONLY_IN_CLOUD` | On-device models can't read PDFs. This runs before the visit, when there is a network. |
| Sentences from your tiles | `PREFER_ON_DEVICE` | Works offline in the room and keeps what you say private. Falls back to the cloud on devices without an on-device model, and labels it. |
| Recap of what you said | `ONLY_ON_DEVICE` | The log of what you said in a clinic is the most sensitive data in the app. Without an on-device model, you get the plain list, never the cloud. |
| Stop, Wait, Speak as is | No model | Communication never waits on AI. |

Every AI result shows **where it ran and how long it took**.

**The meaning guard.** A deterministic [meaning guard](docs/GUARD.md) checks every draft against
the tiles you tapped. It hides any draft that does one of these:
- drops a tile;
- turns a *not yet* into a *yes*;
- adds a feeling or a question you didn't choose.

Each hidden draft is listed with the reason, and the tiles-only sentence is always offered. The
guard is implemented in Swift and TypeScript, and both run the same test vectors.

**Two details from the SDKs, handled explicitly:**
- **Chrome's on-device path ignores `systemInstruction`,** so instructions travel inside the
  prompt.
- **The JS SDK falls back to the cloud only when Nano is *unavailable*, not when it *fails*.** The
  composer retries in the cloud itself, and labels the result "on-device failed, so the cloud
  answered".

## Measured

`shared/eval/benchmark.json` holds 12 things a person needs to say at the sample dental visit. Each
one is a typed sentence plus the tiles that carry the same meaning, and a unit test checks that
the meaning guard accepts the sentence for those tiles.

- **Taps:** 61 with SayAhead for all 12 (tiles, Draft, pick, Speak), against 466 keystrokes to
  type the same sentences into a speech app without word prediction. That is 87% fewer.
- **Drafts:** cloud only, all 12 got a draft that passed the meaning guard on the first try. The
  median was 1.5 s.
- **Timed runs:** the web app's `/benchmark` page times you in the real room and typing the same
  sentence. The visit log shows the taps and seconds for everything you say.

Details and raw reports are in [docs/MEASUREMENTS.md](docs/MEASUREMENTS.md).

## What's in the box

| | Web (Chrome) | iOS |
|---|---|---|
| Room: tiles, drafts, Speak, Show (fullscreen, flip, screen kept awake) | yes | yes |
| Board from a clinic PDF (cloud), then review and edit | yes, beside the handout page | yes |
| Send a board to the phone with a 6-character code (Firestore, 48 h) | send and open | open |
| Visit log on the device, plus the on-device-only recap | yes | yes |
| Diagnostics: model status, timed calls per mode, guardrail probe | yes | yes |
| Benchmark: 12 clinic messages, taps against typing, timed runs, composer run per mode | yes | |
| Taps and time from the first tap to Speak, in the visit log | yes | |
| Works offline after the first load | PWA | native |

**Firebase:**
- AI Logic: Gemini Developer API in the cloud; Gemini Nano and Apple Foundation Models on the
  device.
- App Check: reCAPTCHA Enterprise on the web, the debug provider on the sideloaded iOS build.
- Firestore for shared boards. The rules allow create-once, read by exact code, no listing, and
  expiry after 48 hours.
- Hosting for the web app.

## Repository

```
shared/   one contract for both apps: tiles, prompts, board schema, sample handout, test vectors
web/      Vite + React + TypeScript (src/ai: models, composer, board, recap; src/routes: screens)
ios/      SwiftUI app (XcodeGen), plus SayAheadCore, a Swift package of pure logic tested on Linux CI
docs/     plan, guard spec, measurements
firestore.rules, firebase.json   Firestore rules and Hosting config
```

## Build and run

### Web

```bash
cd web
npm install
npm test             # guard, board and benchmark vectors, share codes, draft parsing
npm run dev          # http://localhost:5173
npm run build        # production build in web/dist (PWA)
npm run test:live    # optional: real cloud calls (board from the sample PDF, composer)
```

The Firebase web config goes in `web/.env.local`:

```
VITE_FB_API_KEY=...
VITE_FB_AUTH_DOMAIN=...
VITE_FB_PROJECT_ID=...
VITE_FB_STORAGE_BUCKET=...
VITE_FB_MESSAGING_SENDER_ID=...
VITE_FB_APP_ID=...
VITE_RECAPTCHA_ENTERPRISE_SITE_KEY=...      # App Check on the hosted site
```

For local development, put an App Check debug token registered in the console in
`web/.env.development.local` as `VITE_APPCHECK_DEBUG_TOKEN=...`. That file is only read by
`vite dev`, so the token never reaches a production build.

**On-device in Chrome:** use desktop Chrome with the built-in AI model turned on (chrome://flags,
search "Prompt API"). Then open the app's Diagnostics page and download the model. Without it,
SayAhead drafts in the cloud and says so.

**Deploy:** `npm run build`, then `firebase deploy --only hosting,firestore` from the repo root.

### iOS (no Mac needed)

1. GitHub Actions builds an unsigned IPA on the `xcode-27` runner (`.github/workflows/ios.yml`).
2. The Firebase config is injected from the `GOOGLE_SERVICE_INFO_PLIST_B64` secret, and an App
   Check debug token from `APPCHECK_DEBUG_TOKEN`.
3. Sideload the IPA with Sideloadly.

On-device inference needs an iPhone with Apple Intelligence (iOS 26 or later). Without it, the app
falls back to the cloud.

**Core logic tests:** `cd ios/Core && swift test`

## Privacy

- What you say in the room stays on your device. It isn't stored in the cloud, and the recap is
  on-device only.
- The handout PDF is sent to Gemini only to build the board. The board drops names, dates of
  birth, phone numbers and ID numbers.
- A shared board holds only the handout vocabulary and expires after 48 hours.
- SayAhead does not give medical advice. The model only phrases what you chose to say.

The sample clinic ("Larkfield Dental Studio") and its handout are fictional and were written for
this project.

## License

[Apache-2.0](LICENSE)
