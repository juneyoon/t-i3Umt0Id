import Foundation

enum ScenarioLanguage: String, CaseIterable, Identifiable, Codable {
    case english = "en"
    case korean = "ko"
    case french = "fr"
    case spanish = "es"
    case italian = "it"
    case chinese = "zh"
    case hindi = "hi"
    case japanese = "ja"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .english: return "English"
        case .korean: return "한국어"
        case .french: return "Français"
        case .spanish: return "Español"
        case .italian: return "Italiano"
        case .chinese: return "中文"
        case .hindi: return "हिन्दी"
        case .japanese: return "日本語"
        }
    }
}
