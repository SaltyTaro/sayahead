import Foundation
import FirebaseCore
import FirebaseAppCheck
import SayAheadCore

/// Opens a board sent from the web app with "Send to my phone". The share lives in Firestore for
/// 48 hours and holds only handout vocabulary. It is read with one REST call carrying an App
/// Check token, so the app doesn't need the whole Firestore SDK for a single document.
enum ShareClient {
    enum Failure: Error, LocalizedError {
        case invalidCode, notFound, offline, failed(String)

        var errorDescription: String? {
            switch self {
            case .invalidCode: return "A code has 6 letters and numbers, like K7P 3QX."
            case .notFound: return "That code has expired or doesn’t exist."
            case .offline: return "You are offline. Opening a code needs the internet."
            case .failed(let reason): return "The board couldn’t be opened (\(reason)). Try again in a moment."
            }
        }
    }

    private struct Document: Decodable {
        struct Fields: Decodable {
            struct Text: Decodable { let stringValue: String }
            let boardJson: Text
        }
        let fields: Fields
    }

    static func fetchBoard(code raw: String) async throws -> VisitBoard {
        let code = ShareCode.normalize(raw)
        guard ShareCode.isValid(code) else { throw Failure.invalidCode }
        guard let options = FirebaseApp.app()?.options, let project = options.projectID else {
            throw Failure.failed("Firebase isn’t configured")
        }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "firestore.googleapis.com"
        components.path = "/v1/projects/\(project)/databases/(default)/documents/shares/\(code)"
        components.queryItems = [URLQueryItem(name: "key", value: options.apiKey)]
        guard let url = components.url else { throw Failure.failed("bad address") }

        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        if let token = try? await AppCheck.appCheck().token(forcingRefresh: false) {
            request.setValue(token.token, forHTTPHeaderField: "X-Firebase-AppCheck")
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch let error as URLError where error.code == .notConnectedToInternet {
            throw Failure.offline
        } catch {
            throw Failure.failed(error.localizedDescription)
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        // Expired shares are unreadable by rule (403); unknown codes are 403 or 404.
        if status == 403 || status == 404 { throw Failure.notFound }
        guard status == 200 else { throw Failure.failed("HTTP \(status)") }
        guard let document = try? JSONDecoder().decode(Document.self, from: data),
              let json = document.fields.boardJson.stringValue.data(using: .utf8) else {
            throw Failure.failed("the shared board is damaged")
        }
        return try BoardNormalizer.normalize(json: json)
    }
}
