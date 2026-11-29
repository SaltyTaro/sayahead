# App Store readiness (iPhone)

## Done in the app

| Requirement | Where |
|---|---|
| App icon, light and dark, no transparency | `ios/Resources/Assets.xcassets/AppIcon.appiconset` |
| Launch screen (sign yellow with the mark) | `UILaunchScreen` in `ios/project.yml` |
| Privacy manifest: no tracking, no data collected, UserDefaults reason CA92.1 | `ios/Resources/PrivacyInfo.xcprivacy` |
| Export compliance: standard HTTPS only | `ITSAppUsesNonExemptEncryption: false` |
| iPhone only, portrait and landscape | `TARGETED_DEVICE_FAMILY: "1"` |
| Dark Mode | Every colour is an asset-catalog colour with a dark variant |
| Dynamic Type | Interface text uses system text styles. Hind scales relative to a text style. The room switches to a single scroll at accessibility sizes. |
| VoiceOver | Every icon-only control has a text label. Selected tiles carry the selected trait. Stop and Wait have hints. |
| Reduce Motion | Press feedback, the Show flip and scroll-to-results are instant when it is on |
| App Check in a store build | App Attest (`StoreAppCheckFactory`). Debug and sideloaded builds use the debug provider. |
| Licence for the bundled font | `ios/Resources/Fonts/Hind-OFL.txt` (SIL Open Font License 1.1) |

## What only the account holder can do

1. **Join the Apple Developer Program** ($99 a year). Then:
   - Create the App ID with the **App Attest** capability.
   - Add the `com.apple.developer.devicecheck.appattest-environment` entitlement (`production`).
2. **Register the iOS app's App Attest provider** in Firebase App Check, then turn on enforcement.
3. **Publish a privacy policy page.** The "Your words" section in Settings is the core of it:
   - what you say stays on the iPhone;
   - the recap is on-device only;
   - only the clinic handout goes to Gemini;
   - shared boards hold handout vocabulary and expire after 48 hours.
4. **Fill in App Privacy in App Store Connect.**
   - **Data not collected:** the developer stores nothing.
   - **Third-party processing:** the handout PDF and the tiles a person sends to Gemini, when the
     cloud is used, are processed by Google to return a result. They are not stored by the app's
     developer and not used for tracking.
5. **Signing:** archive and upload with a distribution certificate. The current CI builds are
   unsigned, for sideloading.

## Listing draft

- **Name:** SayAhead
- **Subtitle:** Say what you mean at the clinic
- **Category:** Medical (secondary: Health & Fitness)
- **Keywords:** AAC, text to speech, speech, nonverbal, autism, ALS, communication, clinic, dentist, offline
- **Description:**

> SayAhead is a communication app for adults who speak through text-to-speech, for when a clinic
> visit goes off script.
>
> **The night before:** import the clinic's handout. SayAhead makes a small board of the words
> and questions this visit is likely to need, each linked to its page.
>
> **In the room:**
> - tap a few tiles, such as Not yet · 3D scan · Noise;
> - SayAhead drafts what you mean on your iPhone, with no internet needed;
> - speak it, or show it in large text.
>
> **Your meaning, kept:** every draft is checked against the tiles you tapped. A draft that drops
> a "not yet" or adds a question you didn't ask is hidden. Stop and Wait never wait on AI.
>
> **Your words stay yours:** what you say stays on your iPhone, and the recap of your visit is
> made on your iPhone only.
>
> SayAhead doesn't give medical advice. It only helps you say what you choose to say.

- **Screenshots:** the `ios-shots` workflow produces simulator captures of every screen. Use the
  room with drafts, Show mode, Prepare and Home.
- **Review notes:**
  - The sample visit works without an account.
  - On-device drafting needs Apple Intelligence. Without it, the app uses Gemini through Firebase
    AI Logic and labels each draft "Cloud".
