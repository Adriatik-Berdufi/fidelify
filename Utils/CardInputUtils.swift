import Foundation

extension String {
    func trimmedCardInput() -> String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func limitedCardInput(to limit: Int) -> String {
        String(prefix(limit))
    }
}

enum CardNumberParser {
    static func nonNegativeInteger(from text: String) -> Int {
        max(0, Int(text.trimmedCardInput()) ?? 0)
    }

    static func positiveInteger(from text: String) -> Int? {
        guard let value = Int(text.trimmedCardInput()), value > 0 else {
            return nil
        }
        return value
    }
}
