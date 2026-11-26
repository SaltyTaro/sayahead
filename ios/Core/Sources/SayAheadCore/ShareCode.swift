import Foundation

/// The 6-character codes from the web app's "Send to my phone". Mirrors web/src/share/share.ts.
public enum ShareCode {
    /// No 0/O, 1/I/L, 2/Z, 5/S, 8/B: easy to read aloud and to type on a phone.
    public static let alphabet = "ACDEFGHJKMNPQRTUVWXY34679"
    public static let length = 6

    /// Uppercases and drops spaces, dashes and anything else that isn't a letter or digit.
    public static func normalize(_ input: String) -> String {
        String(input.uppercased().unicodeScalars
            .filter { ("A"..."Z").contains($0) || ("0"..."9").contains($0) }
            .map(Character.init))
    }

    public static func isValid(_ code: String) -> Bool {
        code.count == length && code.allSatisfy { alphabet.contains($0) }
    }

    /// "K7P3QX" -> "K7P 3QX".
    public static func format(_ code: String) -> String {
        guard code.count == length else { return code }
        return "\(code.prefix(3)) \(code.suffix(3))"
    }
}
