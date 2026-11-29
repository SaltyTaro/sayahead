import SwiftUI

/// Button styles of the sign system. Every one presses to 97% over 120 ms (instant with Reduce
/// Motion) and dims when disabled.
enum SignButtonKind {
    /// Sign yellow with black type: the one primary action on a screen.
    case primary
    /// An ink slab with light type.
    case ink
    /// A white panel with an ink border.
    case outline
}

struct SignButtonStyle: ButtonStyle {
    var kind: SignButtonKind = .outline
    var fullWidth = true

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var fill: Color {
        switch kind {
        case .primary: Theme.sign
        case .ink: Theme.ink
        case .outline: Theme.panel
        }
    }

    private var text: Color {
        switch kind {
        case .primary: Theme.onSign
        case .ink: Theme.inkGlyph
        case .outline: Theme.ink
        }
    }

    private var border: Color {
        kind == .primary ? Theme.onSign : Theme.ink
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: Theme.tap)
            .foregroundStyle(isEnabled ? text : Color.secondary)
            .background(isEnabled ? fill : Theme.panel, in: .rect(cornerRadius: Theme.radius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.radius)
                    .strokeBorder(isEnabled ? border : Theme.line, lineWidth: 2)
            }
            .contentShape(.rect)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Press feedback only, for tiles and cards that draw their own surface.
struct PressableStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(.rect)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == SignButtonStyle {
    static var signPrimary: SignButtonStyle { SignButtonStyle(kind: .primary) }
    static var signInk: SignButtonStyle { SignButtonStyle(kind: .ink) }
    static var signOutline: SignButtonStyle { SignButtonStyle(kind: .outline) }
}

extension ButtonStyle where Self == PressableStyle {
    static var pressable: PressableStyle { PressableStyle() }
}
