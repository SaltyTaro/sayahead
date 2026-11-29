import SwiftUI

/// Something staff may say, from the board's "You may hear". Tapping it tells the model what the
/// person is answering; it is never spoken.
struct PhraseTile: View {
    let phrase: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: "ear")
                    .font(.subheadline.bold())
                    .accessibilityHidden(true)
                Text(phrase)
                    .font(.body)
                    .multilineTextAlignment(.leading)
                if selected {
                    Image(systemName: "checkmark")
                        .font(.subheadline.bold())
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(minHeight: Theme.tap)
            .foregroundStyle(selected ? Theme.onSign : Theme.ink)
            .background(selected ? Theme.sign : Theme.panel, in: .rect(cornerRadius: Theme.radius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.radius)
                    .strokeBorder(selected ? Theme.onSign : Theme.line, lineWidth: selected ? Theme.rule : 1)
            }
        }
        .buttonStyle(.pressable)
        .accessibilityLabel("Staff said: \(phrase)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
