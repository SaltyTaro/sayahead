import Foundation
import PDFKit
import FirebaseAILogic
import SayAheadCore

/// Clinic PDF -> visit board with Gemini, ONLY in the cloud: on-device models can't read PDFs,
/// and this runs the night before, when there is a network.
struct BoardBuilder {
    static let modelName = "gemini-3.5-flash-lite"

    struct Built {
        let board: VisitBoard
        let millis: Int
        let model: String
        let pages: Int?
    }

    /// shared/board.schema.json as a Gemini response schema.
    static var schema: Schema {
        .object(
            properties: [
                "title": .string(description: "Short name of the visit, at most 6 words."),
                "topics": .array(
                    items: .object(
                        properties: [
                            "id": .string(description: "Stable short id such as 't1'."),
                            "label": .string(description: "1 to 3 words, named the way the clinic names it."),
                            "gloss": .string(description: "At most 12 plain words saying what it is, taken only from the document."),
                            "pages": .array(items: .integer(description: "1-based page number in the document."),
                                            minItems: 1, maxItems: 4),
                            "words": .array(items: .string(description: "A related word or short phrase the person might tap, 1 to 3 words."),
                                            minItems: 1, maxItems: 5),
                            "questions": .array(items: .string(description: "A short first-person question, at most 10 words, ending with '?'."),
                                                minItems: 1, maxItems: 3),
                        ],
                        propertyOrdering: ["id", "label", "gloss", "pages", "words", "questions"]),
                    minItems: 3, maxItems: 8),
                "youMayHear": .array(
                    items: .object(
                        properties: [
                            "phrase": .string(description: "Something staff are likely to say, at most 10 words."),
                            "topicId": .string(description: "The id of the topic it belongs to."),
                        ],
                        propertyOrdering: ["phrase", "topicId"]),
                    maxItems: 6),
            ],
            propertyOrdering: ["title", "topics", "youMayHear"])
    }

    let instructions: String

    func build(pdf: Data) async throws -> Built {
        guard FirebaseSetup.isConfigured else { throw ComposeError.firebaseNotConfigured }
        let pages = PDFDocument(data: pdf)?.pageCount
        let ai = FirebaseAI.firebaseAI(backend: .googleAI())
        let model = ai.generativeModel(
            modelName: Self.modelName,
            generationConfig: GenerationConfig(temperature: 0.2, responseMIMEType: "application/json",
                                               responseSchema: Self.schema),
            systemInstruction: ModelContent(role: "system", parts: instructions))
        let clock = ContinuousClock()
        let start = clock.now
        let response = try await model.generateContent(
            InlineDataPart(data: pdf, mimeType: "application/pdf"),
            "Fill in the board from this clinic document.")
        let millis = Composer.millis(start.duration(to: clock.now))
        guard let text = response.text, let data = text.data(using: .utf8) else {
            throw BoardNormalizer.Invalid(description: "The cloud model did not return a board.")
        }
        let board = try BoardNormalizer.normalize(json: data, pageCount: pages)
        return Built(board: board, millis: millis, model: Self.modelName, pages: pages)
    }
}
