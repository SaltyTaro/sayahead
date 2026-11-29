import AVFoundation
import Foundation

/// Speaks text with the system synthesizer. This is the operating system's text-to-speech, not a
/// generative model: all AI inference in the app goes through Firebase AI Logic. Every voice runs on
/// the iPhone, so speech works offline and the words never leave the device.
///
/// Voice choice, most human first: the person's Personal Voice if they turned it on, else the voice
/// they picked, else the most natural English voice installed (Premium, then Enhanced). Asking for
/// "an en-US voice" instead returns the small default voice, which sounds robotic.
@MainActor
final class Speaker: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    static let shared = Speaker()

    @Published private(set) var speaking = false
    @Published private(set) var personalVoiceName: String?
    @Published var usePersonalVoice = UserDefaults.standard.bool(forKey: "usePersonalVoice") {
        didSet { UserDefaults.standard.set(usePersonalVoice, forKey: "usePersonalVoice") }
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
            speak(Self.sample)
        }
    }

    static let sample = "Hello. Please give me a moment to answer."

    /// How to get a more natural voice. Settings names it under Accessibility; searching finds it
    /// on every iOS version.
    static let voiceHelp =
        "In Settings, search for “Voices”, open the Accessibility voices, and choose English. Download a "
        + "voice marked Premium or Enhanced, such as Ava, Zoe or Evan. SayAhead then uses the most natural "
        + "voice on this iPhone. Voices run on the iPhone, so they work offline. "
        + "To speak in your own voice, set up Personal Voice in Settings, then Accessibility."
    /// English voices on this iPhone, most natural first.
    @Published private(set) var voices: [AVSpeechSynthesisVoice] = []

    private let synthesizer = AVSpeechSynthesizer()
    private var voicesObserver: NSObjectProtocol?

    override init() {
        super.init()
        synthesizer.delegate = self
        refreshPersonalVoice()
        refreshVoices()
        // A voice downloaded in Settings shows up without restarting the app.
        voicesObserver = NotificationCenter.default.addObserver(
            forName: AVSpeechSynthesizer.availableVoicesDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshVoices()
                self?.refreshPersonalVoice()
            }
        }
    }

    /// The voice speech uses now, for menus and Diagnostics.
    var currentVoiceName: String {
        guard let voice = currentVoice() else { return "System default" }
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

    private func refreshVoices() {
        let region = AVSpeechSynthesisVoice.currentLanguageCode()
        // Apple's own default for the language beats the old voices (Fred, Junior…) of equal quality.
        let systemDefault = AVSpeechSynthesisVoice(language: region.hasPrefix("en") ? region : "en-US")?.identifier
        voices = AVSpeechSynthesisVoice.speechVoices()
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
    }

    func speak(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        // Play through the speaker even when the ring/silent switch is on: in a clinic the
        // person's voice must always be heard.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio,
                                                         options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }
        let utterance = AVSpeechUtterance(string: trimmed)
        utterance.rate = rate
        utterance.voice = currentVoice()
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }

    func requestPersonalVoice() {
        AVSpeechSynthesizer.requestPersonalVoiceAuthorization { [weak self] _ in
            Task { @MainActor in
                self?.refreshPersonalVoice()
                if self?.personalVoiceName != nil { self?.usePersonalVoice = true }
            }
        }
    }

    private func refreshPersonalVoice() {
        guard AVSpeechSynthesizer.personalVoiceAuthorizationStatus == .authorized else {
            personalVoiceName = nil
            return
        }
        personalVoiceName = AVSpeechSynthesisVoice.speechVoices()
            .first { $0.voiceTraits.contains(.isPersonalVoice) }?.name
    }

    private func currentVoice() -> AVSpeechSynthesisVoice? {
        if usePersonalVoice, AVSpeechSynthesizer.personalVoiceAuthorizationStatus == .authorized,
           let voice = AVSpeechSynthesisVoice.speechVoices().first(where: { $0.voiceTraits.contains(.isPersonalVoice) }) {
            return voice
        }
        if !voiceChoice.isEmpty, let chosen = AVSpeechSynthesisVoice(identifier: voiceChoice) {
            return chosen
        }
        return voices.first ?? AVSpeechSynthesisVoice(language: AVSpeechSynthesisVoice.currentLanguageCode().hasPrefix("en")
                                                      ? AVSpeechSynthesisVoice.currentLanguageCode() : "en-US")
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        Task { @MainActor in self.speaking = true }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in self.finished() }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in self.finished() }
    }

    /// Speech ended: give other apps their full volume back.
    private func finished() {
        speaking = false
        if !synthesizer.isSpeaking {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }
}
