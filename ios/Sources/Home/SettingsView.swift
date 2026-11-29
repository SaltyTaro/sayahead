import SwiftUI

/// The voice, what SayAhead does with your words, and Diagnostics for the curious.
struct SettingsView: View {
    @ObservedObject private var speaker = Speaker.shared
    @Environment(\.dismiss) private var dismiss

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Voice", selection: $speaker.voiceChoice) {
                        Text("Most natural on this iPhone").tag("")
                        ForEach(speaker.voices, id: \.identifier) { voice in
                            Text("\(voice.name) · \(Speaker.qualityLabel(voice))").tag(voice.identifier)
                        }
                    }
                    .pickerStyle(.navigationLink)
                    if let name = speaker.personalVoiceName {
                        Toggle("Use \(name)", isOn: $speaker.usePersonalVoice)
                    } else {
                        Button("Use my Personal Voice") { speaker.requestPersonalVoice() }
                    }
                    LabeledContent("Speed") {
                        Slider(value: $speaker.rate, in: 0.35...0.6) {
                            Text("Speed")
                        } minimumValueLabel: {
                            Image(systemName: "tortoise").accessibilityLabel("Slower")
                        } maximumValueLabel: {
                            Image(systemName: "hare").accessibilityLabel("Faster")
                        }
                    }
                    Button("Try it", systemImage: "speaker.wave.2.fill") { speaker.speak(Speaker.sample) }
                } header: {
                    Text("Voice")
                } footer: {
                    Text("Speaking with \(speaker.currentVoiceName). "
                         + (speaker.onlyStandardVoices ? Speaker.voiceHelp : "Every voice runs on this iPhone and works offline."))
                }

                Section("Your words") {
                    Label("What you say stays on this iPhone. The recap is made on this iPhone only.", systemImage: "lock")
                    Label("Only the clinic handout goes to Gemini in the cloud, to build the board.", systemImage: "cloud")
                    Label("SayAhead doesn’t give medical advice. The AI only phrases what you chose to say.", systemImage: "cross.case")
                }

                Section {
                    NavigationLink {
                        DiagnosticsView()
                    } label: {
                        Label("Diagnostics", systemImage: "stethoscope")
                    }
                } footer: {
                    Text("Model status, App Check, and timed test calls in each inference mode.")
                }

                Section {
                    LabeledContent("Version", value: version)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ground)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}
