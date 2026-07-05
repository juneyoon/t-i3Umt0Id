import SwiftUI

enum AppTheme: String, CaseIterable, Identifiable {
    case paper        = "paper"
    case nightStudio  = "night_studio"
    case warmJournal  = "warm_journal"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .paper:
            return LC("Paper", "페이퍼", "Papier", "Papel", "Carta", "纸张", "पेपर", "ペーパー")
        case .nightStudio:
            return LC("Night Studio", "나이트 스튜디오", "Studio nocturne", "Estudio nocturno", "Studio notturno", "夜间工作室", "नाइट स्टूडियो", "ナイトスタジオ")
        case .warmJournal:
            return LC("Warm Journal", "웜 저널", "Journal chaleureux", "Diario cálido", "Diario caldo", "温暖日记", "वॉर्म जर्नल", "ウォームジャーナル")
        }
    }

    var colorScheme: ColorScheme {
        switch self {
        case .paper:       return .light
        case .nightStudio: return .dark
        case .warmJournal: return .light
        }
    }

    var palette: ThemePalette {
        switch self {
        case .paper:
            return ThemePalette(
                background:  Color(red: 0.965, green: 0.957, blue: 0.937),
                surface:     Color(red: 1.000, green: 1.000, blue: 1.000),
                text:        Color(red: 0.090, green: 0.094, blue: 0.106),
                mutedText:   Color(red: 0.400, green: 0.439, blue: 0.478),
                accent:      Color(red: 0.180, green: 0.435, blue: 0.573),
                divider:     Color(red: 0.847, green: 0.867, blue: 0.890),
                inputBorder: Color(red: 0.710, green: 0.730, blue: 0.760)
            )
        case .nightStudio:
            return ThemePalette(
                background:  Color(red: 0.051, green: 0.063, blue: 0.086),
                surface:     Color(red: 0.090, green: 0.106, blue: 0.133),
                text:        Color(red: 0.953, green: 0.961, blue: 0.973),
                mutedText:   Color(red: 0.604, green: 0.639, blue: 0.698),
                accent:      Color(red: 0.498, green: 0.698, blue: 1.000),
                divider:     Color.white.opacity(0.12),
                inputBorder: Color.white.opacity(0.28)
            )
        case .warmJournal:
            return ThemePalette(
                background:  Color(red: 0.953, green: 0.914, blue: 0.847),
                surface:     Color(red: 0.984, green: 0.965, blue: 0.933),
                text:        Color(red: 0.173, green: 0.141, blue: 0.106),
                mutedText:   Color(red: 0.420, green: 0.353, blue: 0.286),
                accent:      Color(red: 0.180, green: 0.435, blue: 0.573),
                divider:     Color(red: 0.839, green: 0.780, blue: 0.702),
                inputBorder: Color(red: 0.690, green: 0.620, blue: 0.530)
            )
        }
    }
}

struct ThemePalette {
    let background: Color
    let surface: Color
    let text: Color
    let mutedText: Color
    let accent: Color
    let divider: Color
    /// Stronger border used for editable input fields (title, body) to ensure clear affordance.
    let inputBorder: Color
}
