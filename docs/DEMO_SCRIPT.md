# Demo video script (3:00 maximum, English)

Under the rules, the video is 3 minutes or less, in English and uploaded to YouTube, with no
third-party logos or trademarks in shot. Only the first 3 minutes are judged.

## Before recording

### iPhone

- Install the latest IPA (`builds/SayAhead-m5-voicefix.ipa`).
- Download a Premium voice in Settings (search "Voices"), then pick it in SayAhead under Settings,
  then Voice.
- Turn on Do Not Disturb, set brightness high and turn off auto-lock.
- Go to Room → ⋯ → What I said → Clear, so the log starts empty.
- Record with Screen Recording from Control Center, with the microphone off. The app's speech is
  still recorded.

### Laptop

- Start the web app with `cd web && npm run dev`, then open http://localhost:5173 in Chrome.
- Use a clean window with no bookmarks bar, zoomed to 100% or 110%.
- Have `shared/sample/clinic-handout.pdf` ready to drag in.

### Offline proof for shot 1

Turn Airplane Mode on and Wi-Fi off. The Wi-Fi icon in Control Center must not be blue. Show that
state in the first shot.

## Shot list

### 1. 0:00 to 0:30: in the room, offline (iPhone)

| Screen | Voiceover |
|---|---|
| Control Center with Airplane Mode on and Wi-Fi off. Then SayAhead → the yellow "Try the sample visit" sign. | "Mina speaks through text-to-speech. She's at the dentist, and her phone is offline." |
| Tap "We can do the 3D scan now." under You may hear. The black strip shows it. | "The dentist says: we can do the 3D scan now. Not what she planned." |
| Tap Not yet · 3D scan · Noise, then the yellow Draft. | "Three taps: not yet, 3D scan, noise." |
| The readout "On this iPhone · 1.x s · checked" and the drafts. Tap draft 1 → Speak. | "Apple's on-device model drafts it in about a second, and the phone speaks it. Nothing left the phone." |

### 2. 0:30 to 1:15: the night before (laptop, Chrome)

| Screen | Voiceover |
|---|---|
| Home → Prepare a new visit → drop in the clinic PDF → Build my board, with the timer running. | "The night before, she gives SayAhead the clinic's handout. Gemini reads it in the cloud, through Firebase AI Logic, in about ten seconds." |
| Review: topics with page numbers. Click a page link to show the handout open beside it. Edit one word. | "It becomes a small board, the words and questions this visit needs, each linked to its page. She checks it and fixes anything." |
| Send to my phone → the 6-letter code → on the iPhone, Open a board from a code → type it → the board opens. | "One code sends it to her phone. Only the handout's words are shared, and they expire in 48 hours." |

### 3. 1:15 to 2:15: why she can trust it

| Screen | Voiceover |
|---|---|
| iPhone room → tap Stop. It speaks at once. | "Stop and Wait never wait on AI. They speak instantly." |
| Expand "1 draft hidden by the meaning check" and show the reason: it left out "Not yet". | "Every draft is checked against the tiles she tapped. A draft that turns her 'not yet' into a 'yes' is hidden, and she sees why." |
| Speak a draft → Show on screen → Flip → Done. | "She can show her words in big type, flipped to face the dentist." |
| ⋯ → What I said → Make a recap: "Made on this iPhone". | "After the visit, a recap of what she said, made only on the phone. Her words never go to the cloud." |
| Laptop Chrome room with no on-device model. Draft shows the readout "Cloud · 2 s". | "Where there's no on-device model, the same code falls back to Gemini in the cloud, and says so on every draft." |

### 4. 2:15 to 3:00: the result

| Screen | Voiceover |
|---|---|
| Laptop `/benchmark`, the departures board. | "Across 12 clinic messages, SayAhead needs 61 taps where typing needs 466 keystrokes, 87 percent fewer. Every draft passed the meaning check." |
| Home → "How SayAhead uses AI". | "One app, three inference modes: the cloud for reading the handout; on-device first for her words; on-device only for her recap." |
| End card: the SayAhead mark and the tagline. | "SayAhead. Say your own thing when the visit goes off script." |

## Notes

- Say the numbers only as measured (docs/MEASUREMENTS.md). Use the real timing on screen, not a
  rounded one.
- If the iPhone shows "Cloud" in shot 1, it isn't offline. Redo the airplane-mode setup.
- Keep the iOS and Chrome system interface out of close-ups wherever possible. Google, Apple and
  Firebase names spoken in the voiceover are fine, but their logos on screen are not.
- The voiceover can be your own voice or a recorded system voice. Keep it in English.
