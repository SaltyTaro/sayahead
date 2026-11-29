import SwiftUI

/// The black strip under the band. It re-signs at each decision point: what staff just said,
/// drafting, or what you said last.
struct InfoStrip: View {
    enum Sign: Hashable {
        case heard(String)
        case drafting(onDevice: Bool)
        case said(String)
    }

    let sign: Sign
    var clearHeard: (() -> Void)?

    var body: some View {
        HStack(spacing: 12) {
            // A status inset on a black strip is white, as on the web's black bars.
            Inset(symbol: symbol, size: .regular, tone: .white)
            content
                .frame(maxWidth: .infinity, alignment: .leading)
            if case .heard = sign, let clearHeard {
                Button(action: clearHeard) {
                    Label("Clear what staff said", systemImage: "xmark")
                        .labelStyle(.iconOnly)
                        .font(.body.bold())
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.pressable)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .frame(minHeight: 56)
        .background(Theme.frame)
        .accessibilityElement(children: .contain)
    }

    private var symbol: String {
        switch sign {
        case .heard: "ear"
        case .drafting: "hourglass"
        case .said: "speaker.wave.2"
        }
    }

    @ViewBuilder
    private var content: some View {
        switch sign {
        case .heard(let phrase):
            Text("Staff said \(Text("“\(phrase)”").foregroundStyle(.white).bold())")
                .foregroundStyle(Color.white.opacity(0.8))
                .font(.body)
        case .drafting(let onDevice):
            Text(onDevice ? "Drafting on this iPhone…" : "Drafting in the cloud…")
                .font(.body.bold())
                .foregroundStyle(Theme.sign)
        case .said(let text):
            Text("You said \(Text("“\(text)”").foregroundStyle(.white).bold())")
                .foregroundStyle(Color.white.opacity(0.8))
                .font(.body)
                .lineLimit(3)
        }
    }
}
