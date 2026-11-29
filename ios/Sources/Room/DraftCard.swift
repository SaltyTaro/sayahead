import SwiftUI

/// One sentence to speak or show: a numbered draft that passed the meaning guard, or the
/// tiles-only sentence. Tapping it opens it for a last check.
struct DraftCard: View {
    let number: String
    let text: String
    var tag: String?
    var prominent = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 12) {
                Text(number)
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(prominent ? Theme.sign : Theme.ink)
                    .frame(minWidth: 36, minHeight: 36)
                    .background(prominent ? Theme.frame : Theme.ground, in: .rect(cornerRadius: Theme.radius))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    if let tag {
                        Text(tag).font(.footnote.bold()).foregroundStyle(Theme.muted)
                    }
                    Text(text)
                        .font(prominent ? .title3.bold() : .body)
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(minHeight: Theme.tap)
            .background(Theme.panel, in: .rect(cornerRadius: Theme.radius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.radius)
                    .strokeBorder(prominent ? Theme.ink : Theme.lineStrong, lineWidth: prominent ? 2 : 1.5)
            }
        }
        .buttonStyle(.pressable)
        .accessibilityHint("Opens it to speak or show")
    }
}
