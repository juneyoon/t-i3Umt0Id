import Foundation

struct WritingStyleProfile: Identifiable, Equatable, Codable {
    let id: UUID
    var displayName: String
    var basePersona: PersonaMode
    var purposeSummary: String?
    var entryLabelSingular: String
    var entryLabelPlural: String
    var homeTitle: String?
    var promptTone: WritingStyleTone
    var isBuiltIn: Bool
    var isArchived: Bool
    var createdAt: Date
    var updatedAt: Date

    // MARK: - Validation

    var isValid: Bool {
        isDisplayNameValid &&
        isEntryLabelSingularValid &&
        isEntryLabelPluralValid &&
        isPurposeSummaryValid &&
        isHomeTitleValid
    }

    var isDisplayNameValid: Bool {
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed.count <= 30
    }

    var isEntryLabelSingularValid: Bool {
        let trimmed = entryLabelSingular.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed.count <= 20
    }

    var isEntryLabelPluralValid: Bool {
        let trimmed = entryLabelPlural.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed.count <= 24
    }

    var isPurposeSummaryValid: Bool {
        guard let summary = purposeSummary else { return true }
        return summary.count <= 120
    }

    var isHomeTitleValid: Bool {
        guard let title = homeTitle else { return true }
        return title.count <= 40
    }
}

// MARK: - Built-in Profile IDs

extension WritingStyleProfile {
    enum BuiltInID {
        static let aiWriter     = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        static let diaryKeeper  = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
        static let memoir       = UUID(uuidString: "00000000-0000-0000-0000-000000000003")!
    }

    static let builtInAIWriter = WritingStyleProfile(
        id: BuiltInID.aiWriter,
        displayName: "AI Writer",
        basePersona: .aiWriter,
        purposeSummary: "Capture story ideas, scenes, and creative sparks.",
        entryLabelSingular: "Scene",
        entryLabelPlural: "Scenes",
        homeTitle: "What happens next?",
        promptTone: .motivational,
        isBuiltIn: true,
        isArchived: false,
        createdAt: Date(timeIntervalSinceReferenceDate: 0),
        updatedAt: Date(timeIntervalSinceReferenceDate: 0)
    )

    static let builtInDiaryKeeper = WritingStyleProfile(
        id: BuiltInID.diaryKeeper,
        displayName: "Diary Keeper",
        basePersona: .diaryKeeper,
        purposeSummary: "Record daily moments, feelings, and reflections.",
        entryLabelSingular: "Entry",
        entryLabelPlural: "Entries",
        homeTitle: "How was your day?",
        promptTone: .reflective,
        isBuiltIn: true,
        isArchived: false,
        createdAt: Date(timeIntervalSinceReferenceDate: 0),
        updatedAt: Date(timeIntervalSinceReferenceDate: 0)
    )

    static let builtInMemoir = WritingStyleProfile(
        id: BuiltInID.memoir,
        displayName: "Memoir",
        basePersona: .memoir,
        purposeSummary: "Shape life experiences into a lasting personal narrative.",
        entryLabelSingular: "Chapter",
        entryLabelPlural: "Chapters",
        homeTitle: "Your story, in your words.",
        promptTone: .calm,
        isBuiltIn: true,
        isArchived: false,
        createdAt: Date(timeIntervalSinceReferenceDate: 0),
        updatedAt: Date(timeIntervalSinceReferenceDate: 0)
    )

    /// Returns the built-in profile matching the given persona.
    static func builtIn(for persona: PersonaMode) -> WritingStyleProfile {
        switch persona {
        case .aiWriter:      return builtInAIWriter
        case .diaryKeeper:   return builtInDiaryKeeper
        case .memoir:        return builtInMemoir
        }
    }

    var localizedDisplayName: String {
        guard isBuiltIn else { return displayName }
        return basePersona.displayName
    }

    var localizedPurposeSummary: String? {
        guard isBuiltIn else { return purposeSummary }
        switch basePersona {
        case .aiWriter:
            return LC(
                "Capture story ideas, scenes, and creative sparks.",
                "이야기 아이디어와 장면, 창작의 불씨를 담아보세요.",
                "Capturez des idées d’histoire, des scènes et des élans créatifs.",
                "Captura ideas de historias, escenas y chispas creativas.",
                "Raccogli idee, scene e scintille creative.",
                "记录故事灵感、场景和创作火花。",
                "कहानी के विचार, दृश्य और रचनात्मक चिंगारियाँ सहेजें।",
                "物語のアイデアやシーン、創作のひらめきを残しましょう。"
            )
        case .diaryKeeper:
            return LC(
                "Record daily moments, feelings, and reflections.",
                "일상의 순간과 감정, 생각을 기록해 보세요.",
                "Notez les moments du quotidien, vos émotions et vos réflexions.",
                "Registra momentos cotidianos, sentimientos y reflexiones.",
                "Registra momenti quotidiani, emozioni e riflessioni.",
                "记录日常时刻、感受与思考。",
                "रोज़मर्रा के पल, भावनाएँ और मनन दर्ज करें।",
                "日々の出来事や気持ち、振り返りを記録しましょう。"
            )
        case .memoir:
            return LC(
                "Shape life experiences into a lasting personal narrative.",
                "삶의 경험을 오래 남는 개인 서사로 엮어보세요.",
                "Transformez vos expériences de vie en un récit personnel durable.",
                "Convierte tus experiencias en una historia personal duradera.",
                "Trasforma le esperienze di vita in un racconto personale duraturo.",
                "把人生经历写成一段长久保存的个人故事。",
                "जीवन के अनुभवों को एक टिकाऊ निजी कहानी में ढालें।",
                "人生の経験を長く残る自分だけの物語にまとめましょう。"
            )
        }
    }

    var localizedEntryLabelSingular: String {
        guard isBuiltIn else { return entryLabelSingular }
        switch basePersona {
        case .aiWriter:
            return LC("Scene", "장면", "Scène", "Escena", "Scena", "场景", "दृश्य", "シーン")
        case .diaryKeeper:
            return LC("Entry", "기록", "Entrée", "Entrada", "Voce", "记录", "प्रविष्टि", "記録")
        case .memoir:
            return LC("Chapter", "챕터", "Chapitre", "Capítulo", "Capitolo", "章节", "अध्याय", "章")
        }
    }

    var localizedEntryLabelPlural: String {
        guard isBuiltIn else { return entryLabelPlural }
        switch basePersona {
        case .aiWriter:
            return LC("Scenes", "장면들", "Scènes", "Escenas", "Scene", "场景", "दृश्य", "シーン")
        case .diaryKeeper:
            return LC("Entries", "기록들", "Entrées", "Entradas", "Voci", "记录", "प्रविष्टियाँ", "記録")
        case .memoir:
            return LC("Chapters", "챕터들", "Chapitres", "Capítulos", "Capitoli", "章节", "अध्याय", "章")
        }
    }

    var localizedHomeTitle: String? {
        guard isBuiltIn else { return homeTitle }
        switch basePersona {
        case .aiWriter:
            return LC(
                "What happens next?",
                "다음에는 무슨 일이 벌어질까요?",
                "Que se passe-t-il ensuite ?",
                "¿Qué pasa después?",
                "Cosa succede dopo?",
                "接下来会发生什么？",
                "आगे क्या होगा?",
                "次に何が起こるでしょうか？"
            )
        case .diaryKeeper:
            return LC(
                "How was your day?",
                "오늘 하루는 어땠나요?",
                "Comment s’est passée votre journée ?",
                "¿Cómo estuvo tu día?",
                "Com’è andata la tua giornata?",
                "今天过得怎么样？",
                "आज आपका दिन कैसा रहा?",
                "今日はどんな一日でしたか？"
            )
        case .memoir:
            return LC(
                "Your story, in your words.",
                "당신의 이야기, 당신의 말로.",
                "Votre histoire, avec vos mots.",
                "Tu historia, con tus palabras.",
                "La tua storia, con le tue parole.",
                "你的故事，由你亲自讲述。",
                "आपकी कहानी, आपके अपने शब्दों में।",
                "あなたの物語を、あなた自身の言葉で。"
            )
        }
    }
}
