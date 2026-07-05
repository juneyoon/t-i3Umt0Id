import Foundation

enum SearchTextTokenizer {
    static func tokens(in text: String) -> [String] {
        let lowered = text.lowercased()
        var tokens: [String] = []
        let fullRange = lowered.startIndex..<lowered.endIndex
        let separators = CharacterSet.whitespacesAndNewlines
            .union(.punctuationCharacters)
            .union(.symbols)

        lowered.enumerateSubstrings(in: fullRange, options: [.byWords, .localized]) { substring, _, _, _ in
            guard let substring else { return }
            let trimmed = substring.trimmingCharacters(in: separators)
            if !trimmed.isEmpty {
                tokens.append(trimmed)
            }
        }

        if !tokens.isEmpty {
            return tokens
        }

        let compactCharacters = lowered
            .unicodeScalars
            .filter { !separators.contains($0) }
            .map(String.init)

        guard compactCharacters.count > 1 else {
            return compactCharacters
        }

        var bigrams: [String] = []
        for index in 0..<(compactCharacters.count - 1) {
            bigrams.append(compactCharacters[index] + compactCharacters[index + 1])
        }
        return bigrams
    }
}
