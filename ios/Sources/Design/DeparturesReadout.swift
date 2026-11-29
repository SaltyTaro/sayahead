import SwiftUI

/// Where the AI ran and how long it took, set like a departures board: yellow tabular figures on
/// black. Shown above every set of drafts.
struct DeparturesReadout: View {
    let outcome: ComposeOutcome

    var body: some View {
        HStack(spacing: 10) {
            Inset(symbol: symbol, size: .small, tone: .sign)
            Text(label)
                .font(.subheadline.bold().monospacedDigit())
                .foregroundStyle(outcome.source == .error ? Color.white : Theme.sign)
        }
        .padding(.leading, 6)
        .padding(.trailing, 12)
        .padding(.vertical, 6)
        .background(Theme.frame, in: .rect(cornerRadius: Theme.radius))
        .accessibilityElement(children: .combine)
    }

    private var symbol: String {
        switch outcome.source {
        case .onDevice: "iphone"
        case .cloud: "cloud"
        case .error: "exclamationmark.triangle"
        }
    }

    private var label: String {
        var parts: [String] = []
        switch outcome.source {
        case .onDevice: parts.append("On this iPhone")
        case .cloud: parts.append("Cloud")
        case .error: parts.append("AI unavailable")
        }
        if outcome.source != .error { parts.append(Theme.seconds(outcome.millis)) }
        if outcome.repaired { parts.append("second try") }
        if outcome.source != .error { parts.append("checked") }
        return parts.joined(separator: " · ")
    }
}
