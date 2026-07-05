import Foundation

enum InlineImageContent {
    static let tokenAttribute = NSAttributedString.Key("TaleUntoldInlineImageToken")
    private static let pattern = #"\[\[image:([^\]]+)\]\]"#
    private static let regex = try? NSRegularExpression(pattern: pattern)

    enum Block: Equatable {
        case text(String)
        case image(filename: String)
    }

    static func token(for filename: String) -> String {
        "[[image:\(filename)]]"
    }

    static func filename(from token: String) -> String? {
        guard let match = regex?.firstMatch(in: token, range: NSRange(token.startIndex..., in: token)),
              let range = Range(match.range(at: 1), in: token) else {
            return nil
        }
        return String(token[range])
    }

    static func containsInlineImages(in text: String) -> Bool {
        guard let regex else { return false }
        let range = NSRange(text.startIndex..., in: text)
        return regex.firstMatch(in: text, range: range) != nil
    }

    static func referencedFilenames(in text: String) -> [String] {
        blocks(from: text).compactMap { block in
            guard case .image(let filename) = block else { return nil }
            return filename
        }
    }

    static func strippingTokens(from text: String) -> String {
        blocks(from: text).map { block in
            switch block {
            case .text(let value):
                return value
            case .image:
                return ""
            }
        }
        .joined()
    }

    static func blocks(from text: String) -> [Block] {
        guard let regex else {
            return text.isEmpty ? [] : [.text(text)]
        }

        let nsText = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: nsText.length))
        guard !matches.isEmpty else {
            return text.isEmpty ? [] : [.text(text)]
        }

        var blocks: [Block] = []
        var cursor = 0

        for match in matches {
            if match.range.location > cursor {
                let chunk = nsText.substring(with: NSRange(location: cursor, length: match.range.location - cursor))
                if !chunk.isEmpty {
                    blocks.append(.text(chunk))
                }
            }

            let filename = nsText.substring(with: match.range(at: 1))
            blocks.append(.image(filename: filename))
            cursor = match.range.location + match.range.length
        }

        if cursor < nsText.length {
            let tail = nsText.substring(from: cursor)
            if !tail.isEmpty {
                blocks.append(.text(tail))
            }
        }

        return blocks
    }
}