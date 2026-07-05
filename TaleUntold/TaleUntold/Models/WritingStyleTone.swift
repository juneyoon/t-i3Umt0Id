import Foundation

enum WritingStyleTone: String, CaseIterable, Identifiable, Codable {
    case practical
    case reflective
    case motivational
    case analytical
    case calm

    var id: String { rawValue }

    var displayLabel: String {
        switch self {
        case .practical:
            return LC("Practical", "실용적", "Pratique", "Práctico", "Pratico", "务实", "व्यावहारिक", "実用的")
        case .reflective:
            return LC("Reflective", "성찰적", "Réflexif", "Reflexivo", "Riflessivo", "反思型", "चिंतनशील", "内省的")
        case .motivational:
            return LC("Motivational", "동기부여", "Motivant", "Motivador", "Motivazionale", "激励型", "प्रेरक", "モチベーショナル")
        case .analytical:
            return LC("Analytical", "분석적", "Analytique", "Analítico", "Analitico", "分析型", "विश्लेषणात्मक", "分析的")
        case .calm:
            return LC("Calm", "차분함", "Calme", "Sereno", "Calmo", "平静", "शांत", "穏やか")
        }
    }
}
