import SwiftUI
import PDFKit

/// The clinic's handout, opened at the page a topic came from.
struct HandoutView: View {
    let url: URL
    let page: Int
    let title: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            PDFKitView(url: url, page: page)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}

struct PDFKitView: UIViewRepresentable {
    let url: URL
    let page: Int

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.document = PDFDocument(url: url)
        if let target = view.document?.page(at: max(0, page - 1)) {
            DispatchQueue.main.async { view.go(to: target) }
        }
        return view
    }

    func updateUIView(_ uiView: PDFView, context: Context) {}
}
