import AVFoundation
import Foundation

/// Speaks text with the system synthesizer. This is the operating system's text-to-speech, not a
/// generative model: all AI inference in the app goes through Firebase AI Logic. Every voice runs on
/// the iPhone, so speech works offline and the words never leave the device.
///
/// Voice choice, most human first: the person's Personal Voice if they turned it on, else the voice
/// they picked, else the most natural English voice installed (Premium, then Enhanced). Asking for
/// "an en-US voice" instead returns the small default voice, which sounds robotic.
///
/// The synthesizer and the audio session work on their own serial queue (`SpeechEngine`). Loading a
/// Premium voice, stopping speech and activating audio can each take a moment; on the main thread
/// that froze the app when the person switched voices.
@MainActor
final class Speaker: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    static let shared = Speaker()

    @Published private(set) var speaking = false
    @Published private(set) var personalVoiceName: String?
    @Published var usePersonalVoice = UserDefaults.standard.bool(forKey: "usePersonalVoice") {
        didSet {
            UserDefaults.standard.set(usePersonalVoice, forKey: "usePersonalVoice")
            resolveVoice()
        }
    }
    @Published var rate: Float = UserDefaults.standard.object(forKey: "speechRate") as? Float
        ?? AVSpeechUtteranceDefaultSpeechRate {
        didSet { UserDefaults.standard.set(rate, forKey: "speechRate") }
    }
    /// The voice the person picked, by identifier; "" means the most natural English voice
    /// installed. Picking one turns Personal Voice off and says a short sample.
    @Published var voiceChoice: String = UserDefaults.standard.string(forKey: "voiceIdentifier") ?? "" {
        didSet {
            guard voiceChoice != oldValue else { return }
            UserDefaults.standard.set(voiceChoice.isEmpty ? nil : voiceChoice, forKey: "voiceIdentifier")
            usePersonalVoice = false
            resolveVoice()
            speak(Self.sample)
        }
    }
    /// English voices on this iPhone, most natural first.
    @Published private(set) var voices: [AVSpeechSynthesisVoice] = []
    /// The voice speech uses now, resolved once per change rather than on every redraw.
    @Published private(set) var activeVoice: AVSpeechSynthesisVoice?

    static let sample = "Hello. Please give me a moment to answer."

    /// How to get a more natural voice. Settings names it under Accessibility; searching finds it
    /// on every iOS version.
    static let voiceHelp =
        "In Settings, search for “Voices”, open the Accessibility voices, and choose English. Download a "
        + "voice marked Premium or Enhanced, such as Ava, Zoe or Evan. SayAhead then uses the most natural "
        + "voice on this iPhone. Voices run on the iPhone, so they work offline. "
        + "To speak in your own voice, set up Personal Voice in Settings, then Accessibility."

    private let engine = SpeechEngine()
    private var personalVoice: AVSpeechSynthesisVoice?
    private var voicesObserver: NSObjectProtocol?

    override init() {
        super.init()
        engine.synthesizer.delegate = self
        refreshVoices()
        // A voice downloaded in Settings shows up without restarting the app.
        voicesObserver = NotificationCenter.default.addObserver(
            forName: AVSpeechSynthesizer.availableVoicesDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.refreshVoices() }
        }
    }

    /// The voice speech uses now, for menus and Diagnostics.
    var currentVoiceName: String {
        guard let voice = activeVoice else { return "System default" }
        if voice.voiceTraits.contains(.isPersonalVoice) { return "\(voice.name) (Personal Voice)" }
        return "\(voice.name) (\(Self.qualityLabel(voice)))"
    }

    static func qualityLabel(_ voice: AVSpeechSynthesisVoice) -> String {
        switch voice.quality {
        case .premium: return "Premium"
        case .enhanced: return "Enhanced"
        default: return "Standard"
        }
    }

    /// True when no Premium or Enhanced English voice is installed yet.
    var onlyStandardVoices: Bool {
        !voices.contains { $0.quality == .premium || $0.quality == .enhanced }
    }

    func speak(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let utterance = AVSpeechUtterance(string: trimmed)
        utterance.rate = rate
        utterance.voice = activeVoice
        engine.speak(utterance)
    }

    func stop() {
        engine.stop()
    }

    func requestPersonalVoice() {
        AVSpeechSynthesizer.requestPersonalVoiceAuthorization { [weak self] _ in
            Task { @MainActor in
                self?.refreshVoices()
                if self?.personalVoiceName != nil { self?.usePersonalVoice = true }
            }
        }
    }

    /// Reads the installed voices once (it is slow) and resolves the voice in use.
    private func refreshVoices() {
        let all = AVSpeechSynthesisVoice.speechVoices()
        let region = AVSpeechSynthesisVoice.currentLanguageCode()
        // Apple's own default for the language beats the old voices (Fred, Junior…) of equal quality.
        let systemDefault = AVSpeechSynthesisVoice(language: region.hasPrefix("en") ? region : "en-US")?.identifier
        voices = all
            .filter {
                $0.language.hasPrefix("en")
                    && !$0.voiceTraits.contains(.isNoveltyVoice)
                    && !$0.voiceTraits.contains(.isPersonalVoice)
            }
            .sorted { a, b in
                if a.quality.rawValue != b.quality.rawValue { return a.quality.rawValue > b.quality.rawValue }
                if (a.identifier == systemDefault) != (b.identifier == systemDefault) { return a.identifier == systemDefault }
                if (a.language == region) != (b.language == region) { return a.language == region }
                return a.name < b.name
            }
        personalVoice = AVSpeechSynthesizer.personalVoiceAuthorizationStatus == .authorized
            ? all.first { $0.voiceTraits.contains(.isPersonalVoice) }
            : nil
        personalVoiceName = personalVoice?.name
        resolveVoice()
    }

    private func resolveVoice() {
        if usePersonalVoice, let personalVoice {
            activeVoice = personalVoice
        } else if !voiceChoice.isEmpty, let chosen = voices.first(where: { $0.identifier == voiceChoice }) {
            activeVoice = chosen
        } else {
            activeVoice = voices.first
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        Task { @MainActor in self.speaking = true }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in self.speaking = false }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in self.speaking = false }
    }
}

/// Owns the synthesizer and the audio session, and touches them only on one serial queue, off the
/// main thread.
final class SpeechEngine: @unchecked Sendable {
    let synthesizer = AVSpeechSynthesizer()
    private let queue = DispatchQueue(label: "io.github.saltytaro.sayahead.speech", qos: .userInitiated)
    private var sessionReady = false

    func speak(_ utterance: AVSpeechUtterance) {
        queue.async { [self] in
            prepareSession()
            if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }
            synthesizer.speak(utterance)
        }
    }

    func stop() {
        queue.async { [self] in
            synthesizer.stopSpeaking(at: .immediate)
        }
    }

    /// Once: play through the speaker even when the ring/silent switch is on (in a clinic the
    /// person's voice must always be heard). Podcasts pause and music mixes, so the session never
    /// needs to be released between sentences.
    private func prepareSession() {
        guard !sessionReady else { return }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.interruptSpokenAudioAndMixWithOthers])
        try? session.setActive(true)
        sessionReady = true
    }
}
