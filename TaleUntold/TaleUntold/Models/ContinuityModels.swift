import Foundation
import UIKit

struct DraftContext: Equatable {
    let title: String?
    let draftText: String
    let persona: PersonaMode
    let writingStyleID: UUID?
}

struct RelatedMoment: Equatable, Identifiable {
    let momentID: UUID
    let title: String?
    let snippet: String
    let score: Double
    let matchedSignals: [MatchSignal]

    var id: UUID { momentID }
}

enum MatchSignal: String, Equatable {
    case semantic
    case styleMatch
    case temporalProximity
}

struct DeltaPromptOutput: Equatable {
    let headline: String
    let primaryPrompt: String
    let followUpPrompt: String?
}

struct ExplanationText: Equatable {
    let shortReason: String
    let detailReason: String?
}

/// A pending image attachment in the composer, before it is persisted to disk.
struct ComposerAttachment: Identifiable {
    let id = UUID()
    let filename: String
    let image: UIImage

    var token: String {
        InlineImageContent.token(for: filename)
    }
}
