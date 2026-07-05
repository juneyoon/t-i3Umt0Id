import Foundation

struct RelevanceReason {
    enum ReasonType: String {
        case theme
        case time
        case phraseOverlap = "phrase_overlap"
        case mixed
    }

    let type: ReasonType
    let text: String
}

struct RetrievalResult {
    let moment: LifeMoment
    let score: Double
    let reason: RelevanceReason
}
