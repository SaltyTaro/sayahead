import SwiftUI

/// The SayAhead mark from the app icon: a black speech bubble with a sign-yellow arrow pointing
/// ahead. Drawn from the same 64-unit geometry as `web/public/favicon.svg`, cropped to the bubble
/// (x 10–54, y 12–53) so its visible edge sits on the layout gutter.
struct SayAheadMark: View {
    /// Width over height of the cropped mark.
    static let aspectRatio: CGFloat = 44 / 41

    var body: some View {
        Canvas { context, size in
            let s = min(size.width / 44, size.height / 41)
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: (x - 10) * s, y: (y - 12) * s) }

            var bubble = Path()
            bubble.move(to: p(10, 12))
            for point in [p(54, 12), p(54, 42), p(30, 42), p(19, 53), p(19, 42), p(10, 42)] {
                bubble.addLine(to: point)
            }
            bubble.closeSubpath()
            context.fill(bubble, with: .color(Theme.onSign))

            var arrow = Path()
            arrow.move(to: p(21, 27))
            arrow.addLine(to: p(42, 27))
            arrow.move(to: p(35, 20))
            arrow.addLine(to: p(42, 27))
            arrow.addLine(to: p(35, 34))
            context.stroke(arrow, with: .color(Theme.sign),
                           style: StrokeStyle(lineWidth: 5 * s, lineCap: .butt, lineJoin: .miter))
        }
        .aspectRatio(Self.aspectRatio, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
