import SwiftUI

/// A board heading as a sign: a black inset, the title, and a heavy ink rule under both.
struct BoardSectionTitle: View {
    let title: String
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label {
                Text(title).font(.title3.bold()).foregroundStyle(Theme.ink)
            } icon: {
                Inset(symbol: symbol, size: .regular)
            }
            .labelStyle(InsetLabelStyle())
            Rectangle().fill(Theme.ink).frame(height: Theme.rule).accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Icon and title side by side for inset pictograms: centred for one line, `.top` for paragraphs.
struct InsetLabelStyle: LabelStyle {
    var alignment: VerticalAlignment = .center

    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: alignment, spacing: 12) {
            configuration.icon
            configuration.title
        }
    }
}
