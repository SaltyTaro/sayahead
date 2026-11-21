import AVFoundation
import Foundation

/// Speaks text with the system synthesizer. This is the operating system's text-to-speech, not a
/// generative model: all AI inference in the app goes through Firebase AI Logic. If the person has
/// a Personal Voice and allows it, the app speaks in their own voice.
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

    private let synthesizer = AVSpeechSynthesizer()

    override init() {
        super.init()
        synthesizer.delegate = self
        refreshPersonalVoice()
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
        return AVSpeechSynthesisVoice(language: AVSpeechSynthesisVoice.currentLanguageCode().hasPrefix("en")
                                      ? AVSpeechSynthesisVoice.currentLanguageCode() : "en-US")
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
