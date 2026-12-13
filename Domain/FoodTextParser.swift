import Foundation

/// Erkennt Freitext wie „200 g Hähnchen, 1 Skyr und 2 Eier“ – komplett offline.
struct ParsedFood: Equatable, Sendable {
    let text: String
    let item: FoodItem?
    let grams: Double
    /// Menge wurde nicht genannt → typische Portion angenommen.
    let assumedPortion: Bool

    var nutrients: Nutrients { item?.nutrients(grams: grams) ?? .zero }
}

enum FoodTextParser {
    nonisolated(unsafe) private static let separators = try! NSRegularExpression(pattern: #"\s*(?:,|;|\+|\n|\bund\b|\band\b|\bmit\b|\bwith\b)\s*"#, options: [.caseInsensitive])
    nonisolated(unsafe) private static let quantity = try! NSRegularExpression(
        pattern: #"^(\d+(?:[.,]\d+)?|ein|eine|einen|einem|zwei|drei|vier|fünf|halbe?|a|one|two|three)\s*(kg|g|gr|gramm|ml|l|liter|el|tl|stk|stück|x|scheiben?|portionen?|becher|dosen?|glas|gläser)?\.?\s+"#,
        options: [.caseInsensitive])

    private static let words: [String: Double] = [
        "ein": 1, "eine": 1, "einen": 1, "einem": 1, "a": 1, "one": 1, "halb": 0.5, "halbe": 0.5,
        "zwei": 2, "two": 2, "drei": 3, "three": 3, "vier": 4, "fünf": 5,
    ]

    static func parse(_ text: String) -> [ParsedFood] {
        let range = NSRange(text.startIndex..., in: text)
        let marked = separators.stringByReplacingMatches(in: text, range: range, withTemplate: "|")
        return marked.split(separator: "|")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .map(parsePart)
    }

    static func parsePart(_ part: String) -> ParsedFood {
        let nsRange = NSRange(part.startIndex..., in: part)
        guard let match = quantity.firstMatch(in: part, range: nsRange),
              let numberRange = Range(match.range(at: 1), in: part),
              let wholeRange = Range(match.range, in: part) else {
            let item = FoodDatabase.match(part)
            return ParsedFood(text: part, item: item, grams: item?.portion ?? 0, assumedPortion: true)
        }
        let numberText = part[numberRange].lowercased().replacingOccurrences(of: ",", with: ".")
        let amount = Double(numberText) ?? words[numberText] ?? 1
        let unit = Range(match.range(at: 2), in: part).map { part[$0].lowercased() } ?? ""
        let name = String(part[wholeRange.upperBound...])
        let item = FoodDatabase.match(name)
        let portion = item?.portion ?? 100

        let grams: Double
        switch unit {
        case "g", "gr", "gramm", "ml": grams = amount
        case "kg", "l", "liter": grams = amount * 1000
        case "el": grams = amount * 15
        case "tl": grams = amount * 5
        default: grams = amount * portion // Stück, Scheiben, Becher, ohne Einheit
        }
        return ParsedFood(text: part, item: item, grams: grams, assumedPortion: false)
    }
}
