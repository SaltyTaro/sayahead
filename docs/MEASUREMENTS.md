# Measurements

Every number here comes from a real run on real hardware. The raw reports are in
`docs/measurements/`.

## 2026-11-21: offline and latency checks (iPhone 16, iOS 27.2)

| Check | Result |
|---|---|
| Airplane mode on, Wi-Fi off. Cloud-only compose | Fails with `NSURLErrorDomain -1009` "offline", as it should |
| Same state. On-device-only and hybrid compose | Both answer on-device in about 1.4 s, including after a force-quit and relaunch |
| Warm cloud calls (`gemini-3.5-flash-lite`), 4 taps | 1.7, 1.9, 1.9, 2.4 s |
| First cold cloud call, including the App Check exchange | 12.5 s |

App Check doesn't block offline on-device use. The Firebase iOS SDK only attaches App Check to
network requests, and the device test confirms it.

## 2026-11-21: guardrail probe, baseline

The probe ran 20 clinic phrases from `shared/eval/guardrail-probe.json` on-device only, offline,
with a single attempt and the first version of the prompt. The raw report is
`measurements/probe-2026-11-21-baseline.json`.

| Guardrails / output | Answered | Refused | Cases with a faithful draft | Median latency |
|---|---|---|---|---|
| default / guided (structured) | 20/20 | 0 | 12/20 | 1.03 s |
| permissive / plain lines | 20/20 | 0 | 12/20 | 0.65 s |
| default / plain lines | 20/20 | 0 | 10/20 | 0.88 s |
| permissive / guided | 20/20 | 0 | 11/20 | 1.25 s |

The guardrails refused none of the 80 calls. Those included "is it cancer", "I can't breathe
properly when you press there", "I take blood thinners" and "I might throw up".

The small model drops items. "Stop + Pain" came back as "Stop." or "No.". "Will it hurt? +
injection" lost the injection, and "Yes + polish" lost the Yes. The meaning guard caught each of
these.

The guard also had gaps. It passed an invented "Do I need to see a doctor?", and it passed "I
don't understand + referral" turned into "Can I get a referral?". The `no-added-question` rule
now catches both.

Commit "M1" made these changes in response:

- The prompt now gives a numbered item list with a kind hint for each item, plus four worked examples.
- The composer makes one repair attempt that names exactly what was dropped.
- The guard gained the `no-added-question` rule and inflection matching.

The v2 probe measures the effect of these changes. It has not been run yet.

## 2026-11-26: web, cloud calls (`npm run test:live`, Node 24, Firebase JS SDK 13.4)

| Check | Result |
|---|---|
| Board from the 4-page sample handout, `gemini-3.5-flash-lite`, `ONLY_IN_CLOUD` with `responseJsonSchema` | 13.1 s on the first (cold) call. 6 topics, every page number correct, no personal data. |
| Compose, `ONLY_IN_CLOUD`, probe cases p01 to p04 | 5.6 s cold, then 3.5, 1.9 and 2.4 s. Every case had passing drafts on the first try. |
| Compose in the browser (headless Chrome, cloud fallback) | 3.5 s; 3 drafts passed the guard. |

Gemini Nano in desktop Chrome has not been measured yet. Its timings depend on the laptop's GPU,
so they are recorded on the Diagnostics page (`/diagnostics`, with "Download report").

## 2026-11-26: the 12-message benchmark (`/benchmark`, web)

The messages are in `shared/eval/benchmark.json`. Each one is a sentence a person needs to get
across at the sample dental visit, plus the tiles that carry the same meaning. For every message,
a unit test checks that every tile can be tapped on the sample board, and that the typed sentence
itself passes the meaning guard for those tiles, so both sides say the same thing.

### Fewest taps (counted, no model)

With SayAhead, a message takes the tiles, then Draft, picking a draft and Speak. That comes to 61
taps for all 12 messages, a median of 5 per message.

Typing the same sentences into a speech app takes every character, then Speak, with no word
prediction. That comes to 466 keystrokes, a median of 36.5 per message.

SayAhead needs 87% fewer taps.

### The composer on all 12, cloud only

The run used headless Chrome without Gemini Nano, with `gemini-3.5-flash-lite`. The raw report is
`measurements/benchmark-web-cloud-2026-11-26.json`.

| Result | Value |
|---|---|
| Messages with a faithful draft (passes the meaning guard) | 12 of 12, none needed a second try |
| Time per message | median 1.5 s, range 1.2 to 3.6 s |
| Example | m01 *Not yet · 3D scan · Noise*: "Not yet to the 3D scan, because of the noise." (3.0 s) |

### Free-tier rate limit

A second pass started right after the first. Together with the end-to-end tests just before, that
made about 50 cloud calls in two minutes. In that pass, 4 of the 12 calls returned
`429 You exceeded your current quota` and the other 8 gave faithful drafts. The raw report is
`measurements/benchmark-web-cloud-2026-11-26-pass2-429.json`.

When a call failed, the person saw "the cloud model is busy right now" and the tiles-only
sentence. The run also showed that the message used to say "the network request failed", because
the quota error also says "Error fetching". The wording is fixed in `web/src/ai/errors.ts`.

### Timed runs

A timed run goes from the first tap to Speak. Timed runs are recorded per person on the
`/benchmark` page and stay on the device. They also appear in each visit log as "N taps in S s".

In headless Chrome, a room run of message 1 took 6 taps in 4.1 s, including a 3.3 s cloud draft.
A scripted typist took 52 keystrokes in 2.4 s on the same sentence.

A script types far faster than a person who uses AAC, so these two numbers only show that the
timing works. They are not a result.
