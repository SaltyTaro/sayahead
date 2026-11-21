# SayAhead

**Say your own thing when the visit goes off script.**

SayAhead is a communication app for adults who speak through text-to-speech. Before a clinic visit,
it turns the clinic's handout into a small visit board with **Gemini in the cloud**. In the room it
works **fully offline**: you tap a few tiles, the **on-device model** drafts what you mean, and you
speak it. A refusal you tapped is never lost in the rewrite, and *Stop*, *Wait* and *Speak as
typed* work with no AI at all.

Built for the #BuildHybridAI 2026 hackathon with **Firebase AI Logic hybrid inference** on
**iOS** (Apple Foundation Models) and **Chrome** (Gemini Nano).

> Work in progress. The build plan is in [docs/PLAN.md](docs/PLAN.md).

## How it uses hybrid inference

| Feature | Mode | Why |
|---|---|---|
| Board from a clinic PDF | Cloud only | On-device models can't read PDFs. It runs before the visit, when you have a network. |
| Compose a sentence from tiles | Prefer on-device | Works offline in the room and keeps what you say private. Falls back to the cloud on devices without an on-device model. |
| Visit recap | On-device only | The log of what you said is the most sensitive data in the app, so it never leaves the device. |
| Stop / Wait / Speak as typed | No model | Communication never waits on AI. |

Every AI result shows where it ran and how long it took. A deterministic
[meaning guard](docs/GUARD.md) checks every draft against what you tapped, and the same test
cases run against the Swift and TypeScript versions of the guard.

## Repository

```
shared/   contract used by both apps: tiles, prompts, board schema, sample board, test cases
ios/      SwiftUI app (XcodeGen), plus SayAheadCore, a Swift package of pure logic
web/      Vite + React + TypeScript app
docs/     plan, guard spec
```

## Build and run

**Web**

```bash
cd web
npm install
npm test          # shared guard test cases
npm run dev
```

Add the Firebase web config to `web/.env.local` (`VITE_FB_*` keys).

**iOS** (no Mac needed). GitHub Actions builds an unsigned IPA on the `xcode-27` runner
(`.github/workflows/ios.yml`), with the Firebase config injected from the
`GOOGLE_SERVICE_INFO_PLIST_B64` secret. Sideload the IPA with Sideloadly. The app needs an iPhone
with Apple Intelligence (iOS 26 or later) for on-device inference, and falls back to the cloud
without it.

**Core logic tests:** `cd ios/Core && swift test`

## License

[Apache-2.0](LICENSE)
