import Foundation

enum InputMode: String, CaseIterable {
    case text
    case voice

    var displayName: String {
        switch self {
        case .text:
            return LC("Text", "텍스트", "Texte", "Texto", "Testo", "文本", "पाठ", "テキスト")
        case .voice:
            return LC("Voice", "음성", "Voix", "Voz", "Voce", "语音", "आवाज़", "音声")
        }
    }
}
