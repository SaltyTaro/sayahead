import SwiftUI

/// The yellow sign band pinned over the room. Stop and Wait speak at once with no model, so they
/// never wait on AI and are never more than one tap away.
struct SignBand: View {
    let stop: () -> Void
    let wait: () -> Void
    let type: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            ViewThatFits(in: .horizontal) {
                acts(withInsets: true)
                acts(withInsets: false)
            }
            Spacer(minLength: 8)
            // The frame sits inside the label so the whole 48-pt square is the tap target.
            Button(action: type) {
                Label("Type my own words", systemImage: "keyboard")
                    .labelStyle(.iconOnly)
                    // Fixed so the glyph never outgrows its 48-pt square at large text sizes.
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Theme.onSign)
                    .frame(width: Theme.tap, height: Theme.tap)
                    .overlay {
                        RoundedRectangle(cornerRadius: Theme.radius).strokeBorder(Theme.onSign, lineWidth: 2)
                    }
            }
            .buttonStyle(.pressable)
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(Theme.sign)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Theme.onSign).frame(height: Theme.rule)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    private func acts(withInsets: Bool) -> some View {
        HStack(spacing: 14) {
            act("Stop", symbol: "hand.raised", says: "Please stop.", withInset: withInsets, action: stop)
            Rectangle()
                .fill(Theme.onSign)
                .frame(width: Theme.rule, height: 44)
                .accessibilityHidden(true)
            act("Wait", symbol: "pause", says: "Please wait. I’m typing.", withInset: withInsets, action: wait)
        }
    }

    private func act(_ label: String, symbol: String, says: String, withInset: Bool,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if withInset {
                    Inset(symbol: symbol, size: .large, tone: .black)
                }
                Text(label)
                    .font(Theme.display(36, relativeTo: .largeTitle))
                    .foregroundStyle(Theme.onSign)
                    .fixedSize()
            }
            .frame(minHeight: Theme.tap)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(label)
        .accessibilityHint("Says “\(says)” right away")
    }
}
