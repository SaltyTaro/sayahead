import SwiftUI
import UIKit

/// Review a sentence before it is spoken: edit it, speak it, or show it in large text.
struct SaySheet: View {
    let original: String
    let source: String?
    let onSpoken: (_ text: String, _ edited: Bool) -> Void

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var speaker = Speaker.shared
    @State private var text: String
    @State private var showing = false

    init(text: String, source: String?, onSpoken: @escaping (_ text: String, _ edited: Bool) -> Void) {
        original = text
        self.source = source
        self.onSpoken = onSpoken
        _text = State(initialValue: text)
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                TextEditor(text: $text)
                    .font(.title2)
                    .frame(minHeight: 140)
                    .padding(8)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                HStack(spacing: 12) {
                    Button {
                        speaker.speak(text)
                        onSpoken(text, text != original)
                        dismiss()
                    } label: {
                        Label("Speak", systemImage: "speaker.wave.2.fill")
                            .font(.title3.weight(.bold))
                            .frame(maxWidth: .infinity, minHeight: 56)
                    }
                    .buttonStyle(.borderedProminent)
                    Button {
                        onSpoken(text, text != original)
                        showing = true
                    } label: {
                        Label("Show", systemImage: "text.viewfinder")
                            .font(.title3.weight(.bold))
                            .frame(maxWidth: .infinity, minHeight: 56)
                    }
                    .buttonStyle(.bordered)
                }
                Spacer()
            }
            .padding()
            .navigationTitle("Your words")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Back") { dismiss() } }
            }
            .fullScreenCover(isPresented: $showing, onDismiss: { dismiss() }) {
                ShowView(text: text)
            }
        }
    }
}

/// Large, high-contrast text for the person across the room. It can be flipped to face them.
struct ShowView: View {
    let text: String
    @Environment(\.dismiss) private var dismiss
    @State private var flipped = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Text(text)
                .font(.system(size: 200, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.1)
                .foregroundStyle(.yellow)
                .multilineTextAlignment(.center)
                .padding(24)
                .rotationEffect(.degrees(flipped ? 180 : 0))
                .animation(.easeInOut(duration: 0.25), value: flipped)
        }
        .overlay(alignment: .bottom) {
            HStack(spacing: 16) {
                Button { flipped.toggle() } label: {
                    Label("Flip", systemImage: "arrow.up.arrow.down").frame(minWidth: 120, minHeight: 50)
                }
                Button { dismiss() } label: {
                    Label("Done", systemImage: "xmark").frame(minWidth: 120, minHeight: 50)
                }
            }
            .buttonStyle(.bordered)
            .tint(.white)
            .padding(.bottom, 24)
        }
        .statusBarHidden()
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}
