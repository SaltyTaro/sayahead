import SwiftUI

/// The Terminal Yellow sign system on iPhone. Colours live in the asset catalog with dark-mode
/// variants. Yellow means "act here", "selected" or "your words", never decoration. Interface text
/// is San Francisco with Dynamic Type; Hind is used only in the sign band (Stop and Wait) and in
/// Show mode, as the user chose.
enum Theme {
    static let sign = Color("Sign")
    /// Text and rules on sign yellow. The same in both appearances: signs are black on yellow.
    static let onSign = Color("OnSign")
    /// Strong foreground: rules, borders, inset squares. Near-black by day, near-white by night.
    static let ink = Color("Ink")
    /// A glyph drawn on an ink square.
    static let inkGlyph = Color("InkGlyph")
    static let ground = Color("Ground")
    static let panel = Color("Panel")
    static let line = Color("Line")
    static let lineStrong = Color("LineStrong")
    /// Secondary text at 7:1 or better on Ground and Panel in both appearances (the room needs AAA).
    static let muted = Color("Muted")
    /// The black of the info strip and the departures readouts.
    static let frame = Color("Frame")
    static let frameLine = Color("FrameLine")

    /// Sign corners are square.
    static let radius: CGFloat = 2
    /// Heavy rules and selected borders.
    static let rule: CGFloat = 3
    /// The smallest tappable size. Apple's floor is 44; the room uses 48.
    static let tap: CGFloat = 48

    /// Hind for display moments. It scales with Dynamic Type relative to `style`.
    static func display(_ size: CGFloat, relativeTo style: Font.TextStyle = .title, semibold: Bool = false) -> Font {
        .custom(semibold ? "Hind-SemiBold" : "Hind-Bold", size: size, relativeTo: style)
    }

    static func seconds(_ millis: Int) -> String {
        (Double(millis) / 1000).formatted(.number.precision(.fractionLength(1))) + " s"
    }
}
