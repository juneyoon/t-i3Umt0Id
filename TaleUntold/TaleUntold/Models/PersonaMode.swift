import Foundation
import SwiftUI

enum PersonaMode: String, CaseIterable, Identifiable, Codable {
    // Keep persisted raw value for backward compatibility with existing installs.
    case aiWriter = "scenario_writer"
    case diaryKeeper = "diary_keeper"
    // Keep persisted raw value for backward compatibility with existing installs.
    case memoir = "author"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .aiWriter:
            return LC("AI Writer", "AI Writer", "AI Writer", "AI Writer", "AI Writer", "AI Writer", "AI Writer", "AI Writer")
        case .diaryKeeper:
            return LC("Diary Keeper", "다이어리", "Journal personnel", "Diario personal", "Diario personale", "日记", "डायरी", "日記")
        case .memoir:
            return LC("Memoir", "회고록", "Mémoires", "Memorias", "Memorie", "回忆录", "संस्मरण", "回想録")
        }
    }

    var icon: String {
        switch self {
        case .aiWriter: return "sparkles"
        case .diaryKeeper: return "book.closed"
        case .memoir: return "text.book.closed"
        }
    }

    var tagline: String {
        switch self {
        case .aiWriter:
            return LC(
                "Shape ideas with on-device AI support",
                "기기 안의 AI 도움으로 아이디어를 다듬기",
                "Développez vos idées avec une aide IA sur l’appareil",
                "Da forma a tus ideas con ayuda de IA en el dispositivo",
                "Dai forma alle idee con supporto AI sul dispositivo",
                "借助设备端 AI 打磨你的想法",
                "डिवाइस पर चलने वाली AI मदद से अपने विचारों को आकार दें",
                "端末内AIの支援でアイデアを磨く"
            )
        case .diaryKeeper:
            return LC(
                "Daily life, reliably captured",
                "일상을 차분하게 기록",
                "Le quotidien, saisi en toute confiance",
                "La vida diaria, capturada con constancia",
                "La vita quotidiana, raccolta con cura",
                "稳定记录日常生活",
                "दैनिक जीवन को भरोसे के साथ दर्ज करें",
                "日常を安心して記録"
            )
        case .memoir:
            return LC(
                "Turn life moments into a coherent life story",
                "삶의 순간을 하나의 이야기로",
                "Transformez vos moments de vie en un récit cohérent",
                "Convierte los momentos de tu vida en una historia coherente",
                "Trasforma i momenti della tua vita in una storia coerente",
                "把人生片段写成完整故事",
                "जीवन के पलों को एक सार्थक कहानी में बदलें",
                "人生の瞬間を一つの物語に"
            )
        }
    }

    /// Calm, muted hue that identifies this writing type across the UI.
    /// Palette: "Quiet Hours" — low-chroma tones for a graceful senior experience.
    var color: Color {
        switch self {
        case .aiWriter:
            // Indigo #6F7BF7 — creative, assistive, and distinct from reflection modes
            return Color(red: 0.435, green: 0.482, blue: 0.969)
        case .diaryKeeper:
            // Warm Amber #C4956A — daily warmth, handwritten intimacy
            return Color(red: 0.769, green: 0.584, blue: 0.416)
        case .memoir:
            // Dusty Rose Mauve #A8788C — nostalgia, life fully lived
            return Color(red: 0.659, green: 0.471, blue: 0.549)
        }
    }
}

// MARK: - Composer capability matrix
//
// Single source of truth for which tools are available per persona
// (keyboard/media guide §20). Both create and edit entry points must
// consume this mapping — never duplicate the rules in individual views.

extension PersonaMode {
    /// The user can insert photos from their library.
    var supportsImageInsertion: Bool {
        switch self {
        case .diaryKeeper, .memoir: return true
        case .aiWriter: return false
        }
    }

    /// Voice-to-text input is available.
    var supportsVoiceInput: Bool {
        switch self {
        case .memoir: return true
        case .diaryKeeper, .aiWriter: return false
        }
    }

    /// Attachment-based drawing (PencilKit → image export) is available.
    /// Only safe implementation allowed in this scope: dedicated surface → image attachment.
    var supportsDrawing: Bool {
        switch self {
        case .memoir: return true
        case .diaryKeeper, .aiWriter: return false
        }
    }

    /// AI-specific feature buttons (rewrite, continue, summarise, etc.) are available.
    var supportsAIActions: Bool {
        switch self {
        case .aiWriter: return true
        case .diaryKeeper, .memoir: return false
        }
    }
}
