import Foundation

struct ClaritySuggestion: Identifiable, Equatable {
    let id: UUID
    let text: String
}

struct ClaritySuggestionService {
    func suggestions(for paragraph: String) -> [ClaritySuggestion] {
        let base = normalized(paragraph)
        guard base.count >= 24 else { return [] }

        let candidates = [
            removeFillerWords(from: base),
            tightenConnectors(in: base),
            simplifyLeadingPhrase(in: base)
        ]

        var seen = Set<String>()
        var output: [ClaritySuggestion] = []

        for candidate in candidates {
            let cleaned = normalized(candidate)
            guard !cleaned.isEmpty, cleaned != base, cleaned.count >= 12 else { continue }
            guard seen.insert(cleaned.lowercased()).inserted else { continue }
            output.append(ClaritySuggestion(id: UUID(), text: cleaned))
        }

        return output
    }

    private func normalized(_ text: String) -> String {
        text
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func removeFillerWords(from text: String) -> String {
        var result = text
        let fillers = ["really", "very", "just", "actually", "basically", "literally", "quite"]
        for filler in fillers {
            result = result.replacingOccurrences(
                of: "\\b\(NSRegularExpression.escapedPattern(for: filler))\\b\\s*",
                with: "",
                options: [.regularExpression, .caseInsensitive]
            )
        }
        return result
    }

    private func tightenConnectors(in text: String) -> String {
        text
            .replacingOccurrences(of: ", and", with: ".")
            .replacingOccurrences(of: ", but", with: ".")
            .replacingOccurrences(of: " in order to ", with: " to ")
            .replacingOccurrences(of: " due to the fact that ", with: " because ")
    }

    private func simplifyLeadingPhrase(in text: String) -> String {
        var result = text
        let prefixes = [
            "I think that ",
            "I feel like ",
            "I would say that ",
            "To be honest, ",
            "In my opinion, "
        ]

        for prefix in prefixes {
            if result.lowercased().hasPrefix(prefix.lowercased()) {
                result = String(result.dropFirst(prefix.count))
                break
            }
        }

        guard let first = result.first else { return text }
        return String(first).uppercased() + result.dropFirst()
    }
}
