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
            let size = subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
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
            let size = subview.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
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

extension ChosenItem {
    /// A refusal (No, Not yet, Stop, Wait) the meaning guard must never lose.
    var isRefusal: Bool {
        if case .core(let tile) = self { return tile.polarity == .negative }
        return false
    }
}

/// A board tile: a square sign. Selected is sign yellow with a heavy black border and a tick, so
/// it never relies on colour alone.
struct TileButton: View {
    let item: ChosenItem
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(item.display)
                    .font(.headline)
                    .multilineTextAlignment(.leading)
                if selected {
                    Image(systemName: "checkmark")
                        .font(.subheadline.bold())
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minHeight: Theme.tap)
            .foregroundStyle(selected ? Theme.onSign : Theme.ink)
            .background(selected ? Theme.sign : Theme.panel, in: .rect(cornerRadius: Theme.radius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.radius)
                    .strokeBorder(selected ? Theme.onSign : Theme.lineStrong, lineWidth: selected ? Theme.rule : 1.5)
            }
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// A tile in the message row. Tapping it takes it out. Refusals are black with yellow type, a
/// yellow border and a raised hand, so a "not yet" never reads by colour alone.
struct MessageChip: View {
    let item: ChosenItem
    let remove: () -> Void

    var body: some View {
        let refusal = item.isRefusal
        Button(action: remove) {
            // Sized so a typical three-tile message (Not yet · 3D scan · Noise) fits one row.
            HStack(spacing: 6) {
                if refusal {
                    Image(systemName: "hand.raised.fill")
                        .font(.footnote.bold())
                        .accessibilityHidden(true)
                }
                Text(item.display).font(.headline)
                Image(systemName: "xmark")
                    .font(.caption.bold())
                    .accessibilityHidden(true)
            }
            .padding(.leading, 12)
            .padding(.trailing, 10)
            .frame(minHeight: Theme.tap)
            .foregroundStyle(refusal ? Theme.sign : Theme.ink)
            .background(refusal ? Theme.frame : Theme.panel, in: .rect(cornerRadius: Theme.radius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.radius)
                    .strokeBorder(refusal ? Theme.sign : Theme.ink, lineWidth: Theme.rule)
            }
        }
        .buttonStyle(.pressable)
        .accessibilityLabel("Remove \(item.display)")
    }
}
