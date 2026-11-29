import SwiftUI

/// A pictogram on a sign panel: an SF Symbol centred in a square. Ink square with a light glyph on
/// the page; always black with a white glyph on the yellow band and on dark strips.
struct Inset: View {
    enum Size {
        case small, regular, large
    }

    enum Tone {
        /// Follows the appearance: black square by day, light square by night.
        case ink
        /// Always a black square with a white glyph, for the yellow band and the black strip.
        case black
        /// A yellow square with a black glyph, for the primary action.
        case sign
        /// A white square with a black glyph, for status on a black strip.
        case white
    }

    let symbol: String
    var size: Size = .regular
    var tone: Tone = .ink

    @ScaledMetric(relativeTo: .footnote) private var smallSide: CGFloat = 24
    @ScaledMetric(relativeTo: .body) private var regularSide: CGFloat = 32
    @ScaledMetric(relativeTo: .title) private var largeSide: CGFloat = 52

    private var side: CGFloat {
        switch size {
        case .small: min(smallSide, 40)
        case .regular: min(regularSide, 52)
        case .large: min(largeSide, 76)
        }
    }

    private var fill: Color {
        switch tone {
        case .ink: Theme.ink
        case .black: Theme.onSign
        case .sign: Theme.sign
        case .white: .white
        }
    }

    private var glyph: Color {
        switch tone {
        case .ink: Theme.inkGlyph
        case .black: .white
        case .sign, .white: Theme.onSign
        }
    }

    var body: some View {
        Image(systemName: symbol)
            .symbolVariant(.fill)
            .font(.system(size: side * 0.52, weight: .bold))
            .foregroundStyle(glyph)
            .frame(width: side, height: side)
            .background(fill, in: .rect(cornerRadius: Theme.radius))
            .accessibilityHidden(true)
    }
}
