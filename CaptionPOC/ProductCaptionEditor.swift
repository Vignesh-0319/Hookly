import FoundationModels
import SwiftUI

struct ProductCaptionEditor: View {
    @Binding var draft: AdDraft
    @State private var isGenerating = false
    @State private var message: String?

    private var productName: String {
        draft.productName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        Form {
            Section("Product") {
                TextField("What is your product called?", text: $draft.productName)
                if SystemLanguageModel.default.availability == .available {
                    Button(isGenerating ? "Generating…" : "Generate caption") {
                        Task { await generateCaption() }
                    }
                    .disabled(productName.isEmpty || isGenerating)
                } else {
                    Text("On-device caption generation is unavailable. You can write a caption below.")
                }
                if let message { Text(message) }
            }
            Section("Caption") {
                TextField("Write or edit your caption", text: $draft.caption, axis: .vertical)
            }
        }
    }

    @MainActor
    private func generateCaption() async {
        let name = productName
        guard !name.isEmpty, !isGenerating else { return }
        let originalCaption = draft.caption
        let draftID = draft.id
        isGenerating = true
        message = nil
        defer { isGenerating = false }

        do {
            let caption = try await ProductCaptionGenerator.caption(for: name)
            guard draft.id == draftID, productName == name, draft.caption == originalCaption else { return }
            if caption.isEmpty {
                message = "No caption was generated. Try again or write your own."
            } else {
                draft.caption = caption
            }
        } catch {
            message = "Couldn’t generate a caption. Try again or write your own."
        }
    }
}
