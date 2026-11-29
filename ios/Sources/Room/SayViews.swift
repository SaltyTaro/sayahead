import SwiftUI
import UIKit

/// Review a sentence before it is spoken: edit it, speak it, or show it in large text.
struct SaySheet: View {
    let original: String
    let source: String?
    /// Called once the words are spoken or put on screen (`shown`).
    let onSpoken: (_ text: String, _ edited: Bool, _ shown: Bool) -> Void

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var speaker = Speaker.shared
    @State private var text: String
    @State private var showing = false

    init(text: String, source: String?, onSpoken: @escaping (_ text: String, _ edited: Bool, _ shown: Bool) -> Void) {
        original = text
        self.source = source
        self.onSpoken = onSpoken
        _text = State(initialValue: text)
    }

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var origin: String {
        var label = switch source {
        case nil: "Tiles only, no AI"
        case .some("on-device"): "Drafted on this iPhone"
        default: "Drafted in the cloud"
        }
        if text != original { label += " · edited" }
        return label
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(origin)
                        .font(.footnote.bold())
                        .foregroundStyle(Theme.muted)
                    TextEditor(text: $text)
                        .font(.title2)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 140)
                        .padding(10)
                        .background(Theme.panel, in: .rect(cornerRadius: Theme.radius))
                        .overlay {
                            RoundedRectangle(cornerRadius: Theme.radius).strokeBorder(Theme.ink, lineWidth: 2)
                        }
                        .accessibilityLabel("Your words")
                    Button {
                        speaker.speak(trimmed)
                        onSpoken(trimmed, trimmed != original, false)
                        dismiss()
                    } label: {
                        Label("Speak", systemImage: "speaker.wave.2.fill").font(.title3.bold())
                    }
                    .buttonStyle(.signPrimary)
                    .disabled(trimmed.isEmpty)
                    Button {
                        onSpoken(trimmed, trimmed != original, true)
                        showing = true
                    } label: {
                        Label("Show on screen", systemImage: "text.viewfinder").font(.title3.bold())
                    }
                    .buttonStyle(.signOutline)
                    .disabled(trimmed.isEmpty)
                }
                .padding()
            }
            .background(Theme.ground)
            .navigationTitle("Your words")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Back") { dismiss() } }
            }
            .fullScreenCover(isPresented: $showing, onDismiss: { dismiss() }) {
                ShowView(text: trimmed)
            }
        }
    }
}

/// The sign band becomes the whole screen: your words in sign yellow on black, as large as they
/// fit, for the person across the room. It can be flipped to face them.
struct ShowView: View {
    let text: String

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var flipped = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Text(text)
                .font(Theme.display(200, relativeTo: .largeTitle))
                .minimumScaleFactor(0.1)
                .foregroundStyle(Theme.sign)
                .multilineTextAlignment(.center)
                // Rotate first, then pad, so a flipped sentence never slides under Flip and Done.
                .rotationEffect(.degrees(flipped ? 180 : 0))
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: flipped)
                .padding(.horizontal, 24)
                .padding(.top, 24)
                .padding(.bottom, 96)
                .dynamicTypeSize(.large)
        }
        .overlay(alignment: .bottom) {
            HStack(spacing: 16) {
                Button {
                    flipped.toggle()
                } label: {
                    Label("Flip", systemImage: "arrow.up.arrow.down")
                }
                Button {
                    dismiss()
                } label: {
                    Label("Done", systemImage: "xmark")
                }
            }
            .buttonStyle(ShowButtonStyle())
            .padding(.horizontal)
            .padding(.bottom, 20)
        }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}

/// White-outlined controls on the black Show screen.
private struct ShowButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(minWidth: 132, minHeight: 56)
            .background(configuration.isPressed ? Color.white.opacity(0.15) : Color.clear,
                        in: .rect(cornerRadius: Theme.radius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.radius).strokeBorder(.white, lineWidth: 2)
            }
            .contentShape(.rect)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
