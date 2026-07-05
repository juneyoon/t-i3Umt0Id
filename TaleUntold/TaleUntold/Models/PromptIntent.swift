import Foundation

enum PromptIntent: String, CaseIterable, Identifiable {
    case dailyReflection = "daily_reflection"
    case topicExplore = "topic_explore"
    case legacyOutline = "legacy_outline"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .dailyReflection:
            return LC("Daily Reflection", "하루 돌아보기", "Réflexion quotidienne", "Reflexión diaria", "Riflessione quotidiana", "每日回顾", "दैनिक चिंतन", "今日のふり返り")
        case .topicExplore:
            return LC("Topic Explore", "주제 탐색", "Explorer un thème", "Explorar tema", "Esplora tema", "主题探索", "विषय 탐색", "テーマ探索")
        case .legacyOutline:
            return LC("Legacy Outline", "레거시 개요", "Plan d’héritage", "Esquema de legado", "Schema dell’eredità", "传承大纲", "विरासत रूपरेखा", "レガシー概要")
        }
    }
}
