import SwiftUI
import SayAheadCore

/// Lays out children left to right and wraps onto new lines.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            maxX = max(maxX, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: proposal.width ?? maxX, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

/// Colour roles shared by tiles, chips and the message bar.
enum TileRole {
    case refusal, answer, feeling, question, boardTerm, boardQuestion

    static func of(_ item: ChosenItem) -> TileRole {
        switch item {
        case .core(let tile):
            if tile.polarity == .negative { return .refusal }
            switch tile.kind {
            case .immediate, .response: return .answer
            case .feeling: return .feeling
            case .question: return .question
            }
        case .term: return .boardTerm
        case .question: return .boardQuestion
        }
    }

    var color: Color {
        switch self {
        case .refusal: return Color(red: 0.80, green: 0.22, blue: 0.20)
        case .answer: return Color(red: 0.36, green: 0.42, blue: 0.50)
        case .feeling: return Color(red: 0.52, green: 0.33, blue: 0.75)
        case .question: return Color(red: 0.13, green: 0.45, blue: 0.80)
        case .boardTerm: return Color(red: 0.11, green: 0.52, blue: 0.47)
        case .boardQuestion: return Color(red: 0.25, green: 0.36, blue: 0.72)
        }
    }
}

struct TileButton: View {
    let item: ChosenItem
    let selected: Bool
    let action: () -> Void

    var body: some View {
        let color = TileRole.of(item).color
        Button(action: action) {
            Text(item.display)
                .font(.body.weight(.semibold))
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(minHeight: 44)
                .foregroundStyle(selected ? Color.white : color)
                .background(selected ? color : color.opacity(0.13), in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(color.opacity(selected ? 0 : 0.35)))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// A selected item in the message bar. Tapping it removes it.
struct MessageChip: View {
    let item: ChosenItem
    let remove: () -> Void

    var body: some View {
        let color = TileRole.of(item).color
        Button(action: remove) {
            HStack(spacing: 4) {
                Text(item.display).font(.callout.weight(.semibold))
                Image(systemName: "xmark").font(.caption2.weight(.bold))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .foregroundStyle(.white)
            .background(color, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Remove \(item.display)")
    }
}

/// "on-device · 0.7 s" or "cloud · 1.9 s": where the AI ran, always shown.
struct SourceBadge: View {
    let outcome: ComposeOutcome

    var body: some View {
        let (icon, label, color): (String, String, Color) = {
            switch outcome.source {
            case .onDevice: return ("iphone", "on-device", .green)
            case .cloud: return ("cloud", "cloud", .blue)
            case .error: return ("exclamationmark.triangle", "AI unavailable", .orange)
            }
        }()
        HStack(spacing: 4) {
            Image(systemName: icon)
            Text(label)
            if outcome.source != .error {
                Text("· \(String(format: "%.1f", Double(outcome.millis) / 1000)) s")
            }
            if outcome.repaired { Text("· repaired") }
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(color.opacity(0.12), in: Capsule())
        .accessibilityElement(children: .combine)
    }
}
