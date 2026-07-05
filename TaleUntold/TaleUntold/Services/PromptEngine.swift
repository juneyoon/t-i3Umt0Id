import Foundation

struct PromptOutput {
    let primaryPrompt: String
    let optionalFollowUp: String?
    let safetyNotes: [String]
}

@MainActor
final class PromptEngine {
    private let retrieval: RetrievalService

    private static let maxPrimaryPromptLength = 220
    private static let maxFollowUpLength = 180

    init(retrieval: RetrievalService? = nil) {
        self.retrieval = retrieval ?? RetrievalService()
    }

    func generatePrompt(
        intent: PromptIntent,
        persona: PersonaMode,
        styleProfile: WritingStyleProfile? = nil,
        language: ScenarioLanguage = .english
    ) -> PromptOutput {
        let contextResults = retrieval.search(query: contextQuery(for: intent, persona: persona, language: language), topK: 5)

        if contextResults.isEmpty {
            return fallbackPrompt(intent: intent, persona: persona, styleProfile: styleProfile, language: language)
        }

        return buildPrompt(intent: intent, persona: persona, styleProfile: styleProfile, language: language, contexts: contextResults)
    }

    func refreshPrompt(
        intent: PromptIntent,
        persona: PersonaMode,
        styleProfile: WritingStyleProfile? = nil,
        language: ScenarioLanguage = .english
    ) -> PromptOutput {
        let pool = promptPool(for: intent, persona: persona, language: language)
        guard !pool.isEmpty else {
            return fallbackPrompt(intent: intent, persona: persona, styleProfile: styleProfile, language: language)
        }
        let idx = Int.random(in: 0..<pool.count)
        let (primary, followUp) = pool[idx]
        let styledPrimary = applyStyleFraming(to: primary, styleProfile: styleProfile)
        return PromptOutput(
            primaryPrompt: styledPrimary,
            optionalFollowUp: followUp,
            safetyNotes: localizedSafetyNotes(contextAware: false, foundContext: true, language: language)
        )
    }

    // MARK: - Home Rotation API

    /// Returns the number of primary refresh variants for the given intent and persona.
    /// Language is irrelevant to pool size; uses English as a stable reference.
    func refreshVariantCount(intent: PromptIntent, persona: PersonaMode) -> Int {
        promptPool(for: intent, persona: persona, language: .english).count
    }

    /// Returns the full ordered refresh pool as PromptOutput values with style framing applied.
    /// HomeViewModel indexes directly into this array using its rotation cursor.
    func orderedRefreshPool(
        intent: PromptIntent,
        persona: PersonaMode,
        styleProfile: WritingStyleProfile?,
        language: ScenarioLanguage
    ) -> [PromptOutput] {
        let pool = promptPool(for: intent, persona: persona, language: language)
        return pool.map { (primary, followUp) in
            let styledPrimary = applyStyleFraming(to: primary, styleProfile: styleProfile)
            return PromptOutput(
                primaryPrompt: styledPrimary,
                optionalFollowUp: followUp,
                safetyNotes: localizedSafetyNotes(contextAware: false, foundContext: true, language: language)
            )
        }
    }

    // MARK: - Private

    private func contextQuery(for intent: PromptIntent, persona: PersonaMode, language: ScenarioLanguage) -> String {
        switch (intent, persona) {
        case (.dailyReflection, .aiWriter):
            return L(language, "creative scene today", "오늘의 창작 장면", "scène créative d’aujourd’hui", "escena creativa de hoy", "scena creativa di oggi", "今天的创作场景", "आज का रचनात्मक दृश्य", "今日の創作シーン")
        case (.dailyReflection, .diaryKeeper):
            return L(language, "daily reflection moment", "오늘의 돌아볼 순간", "moment de réflexion du jour", "momento de reflexión del día", "momento di riflessione della giornata", "今日值得回顾的时刻", "आज का मनन योग्य पल", "今日振り返りたい瞬間")
        case (.dailyReflection, .memoir):
            return L(language, "memoir chapter moment", "회고록의 한 장면", "moment de chapitre de mémoires", "momento de capítulo de memorias", "momento da capitolo di memorie", "回忆录章节片段", "संस्मरण अध्याय का पल", "回想録の一場面")
        case (.topicExplore, _):
            return L(language, "meaningful life pattern", "의미 있는 삶의 패턴", "schéma de vie significatif", "patrón de vida significativo", "schema di vita significativo", "有意义的人生模式", "जीवन का अर्थपूर्ण पैटर्न", "意味のある人生のパターン")
        case (.legacyOutline, _):
            return L(language, "life narrative chapter", "삶의 이야기 챕터", "chapitre du récit de vie", "capítulo del relato de vida", "capitolo del racconto di vita", "人生叙事章节", "जीवन कथा का अध्याय", "人生の物語の章")
        }
    }

    private func buildPrompt(
        intent: PromptIntent,
        persona: PersonaMode,
        styleProfile: WritingStyleProfile?,
        language: ScenarioLanguage,
        contexts: [RetrievalResult]
    ) -> PromptOutput {
        let contextHint = localizedContextHint(from: contexts.first, language: language)
        let (primary, followUp) = localizedPromptPair(
            for: intent,
            persona: persona,
            language: language,
            contextHint: contextHint
        )

        let styledPrimary = applyStyleFraming(to: String(primary.prefix(Self.maxPrimaryPromptLength)), styleProfile: styleProfile)
        return PromptOutput(
            primaryPrompt: styledPrimary,
            optionalFollowUp: followUp.map { String($0.prefix(Self.maxFollowUpLength)) },
            safetyNotes: localizedSafetyNotes(contextAware: true, foundContext: true, language: language)
        )
    }

    private func fallbackPrompt(
        intent: PromptIntent,
        persona: PersonaMode,
        styleProfile: WritingStyleProfile?,
        language: ScenarioLanguage
    ) -> PromptOutput {
        let pool = promptPool(for: intent, persona: persona, language: language)
        guard let (primary, followUp) = pool.randomElement() else {
            return PromptOutput(primaryPrompt: "", optionalFollowUp: nil, safetyNotes: [])
        }
        let styledPrimary = applyStyleFraming(to: primary, styleProfile: styleProfile)
        return PromptOutput(
            primaryPrompt: styledPrimary,
            optionalFollowUp: followUp,
            safetyNotes: localizedSafetyNotes(contextAware: false, foundContext: false, language: language)
        )
    }

    /// Applies style-specific vocabulary framing to a base prompt.
    /// If the style profile is nil or a built-in, returns the prompt unchanged.
    private func applyStyleFraming(to prompt: String, styleProfile: WritingStyleProfile?) -> String {
        guard
            let style = styleProfile,
            !style.isBuiltIn,
            !prompt.isEmpty
        else { return prompt }

        let label = style.entryLabelSingular
        let name = style.displayName
        let hint: String
        if let summary = style.purposeSummary, !summary.isEmpty {
            // Sanitize user-controlled content before embedding in prompt to prevent injection.
            let sanitizedName = String(name.prefix(40))
            let sanitizedSummary = summary
                .components(separatedBy: .newlines).joined(separator: " ")
                .prefix(100)
            hint = "(\(sanitizedName) — \(sanitizedSummary))"
        } else {
            hint = "(\(String(name.prefix(40))))"
        }
        // Append a lightweight style hint without overwriting the base prompt
        let combined = "\(prompt) \(hint)"
        return String(combined.prefix(220))
    }

    private func localizedContextHint(from result: RetrievalResult?, language: ScenarioLanguage) -> String {
        guard let result else { return "" }
        let fallbackTitle = L(language, "a meaningful moment", "의미 있는 순간", "un moment marquant", "un momento significativo", "un momento significativo", "一个重要时刻", "एक अर्थपूर्ण पल", "大切な瞬間")
        let title = String((result.moment.title ?? fallbackTitle).prefix(40))
        return L(
            language,
            "You recently wrote about: \"\(title)\"",
            "최근에 쓴 내용: \"\(title)\"",
            "Vous avez récemment écrit sur : \"\(title)\"",
            "Hace poco escribiste sobre: \"\(title)\"",
            "Di recente hai scritto di: \"\(title)\"",
            "你最近写过：\"\(title)\"",
            "आपने हाल ही में यह लिखा था: \"\(title)\"",
            "最近書いた内容: \"\(title)\""
        )
    }

    private func localizedPromptPair(
        for intent: PromptIntent,
        persona: PersonaMode,
        language: ScenarioLanguage,
        contextHint: String
    ) -> (String, String?) {
        switch (intent, persona) {
        case (.dailyReflection, .aiWriter):
            return (
                contextHint.isEmpty
                    ? L(language, "Imagine a scene from today that surprised you. What tension lived inside it?", "오늘 있었던 일 중 의외였던 순간을 장면으로 떠올려보세요. 그 안에는 어떤 긴장이 있었나요?", "Imaginez une scène d’aujourd’hui qui vous a surpris. Quelle tension y vivait ?", "Imagina una escena de hoy que te sorprendió. ¿Qué tensión había dentro de ella?", "Immagina una scena di oggi che ti ha sorpreso. Quale tensione c’era dentro?", "想象今天一个让你意外的场景。里面藏着什么张力？", "आज का वह दृश्य सोचिए जिसने आपको चौंका दिया। उसके भीतर कौन-सा तनाव था?", "今日あなたを驚かせた場面を思い描いてください。そこにはどんな緊張感がありましたか？")
                    : L(language, "\(contextHint). What new scene does today add to that story?", "\(contextHint). 오늘은 그 이야기 위에 어떤 새로운 장면이 더해졌나요?", "\(contextHint). Quelle nouvelle scène cette journée ajoute-t-elle à cette histoire ?", "\(contextHint). ¿Qué escena nueva añade hoy a esa historia?", "\(contextHint). Quale nuova scena aggiunge oggi a quella storia?", "\(contextHint)。今天又为那个故事添上了怎样的新场景？", "\(contextHint). आज ने उस कहानी में कौन-सा नया दृश्य जोड़ा?", "\(contextHint)。今日という日は、その物語にどんな新しい場面を加えましたか？"),
                L(language, "If you could rewrite one moment from today, what would change?", "오늘의 한 순간을 다시 쓴다면 무엇을 바꾸고 싶나요?", "Si vous pouviez réécrire un moment d’aujourd’hui, que changeriez-vous ?", "Si pudieras reescribir un momento de hoy, ¿qué cambiarías?", "Se potessi riscrivere un momento di oggi, cosa cambieresti?", "如果你能重写今天的一个瞬间，你会改什么？", "अगर आप आज के एक पल को फिर से लिख पाते, तो क्या बदलते?", "今日のひと場面を書き直せるなら、何を変えますか？")
            )
        case (.dailyReflection, .diaryKeeper):
            return (
                contextHint.isEmpty
                    ? L(language, "What is one moment from today worth remembering?", "오늘 하루 중 기억해두고 싶은 순간은 무엇인가요?", "Quel moment d’aujourd’hui mérite d’être retenu ?", "¿Qué momento de hoy vale la pena recordar?", "Qual è un momento di oggi che vale la pena ricordare?", "今天有哪些值得记住的瞬间？", "आज का कौन-सा पल याद रखने लायक है?", "今日の中で覚えておきたい瞬間は何ですか？")
                    : L(language, "\(contextHint). How does today connect to that thread?", "\(contextHint). 오늘은 그 흐름과 어떻게 이어지나요?", "\(contextHint). Comment la journée d’aujourd’hui se relie-t-elle à ce fil ?", "\(contextHint). ¿Cómo se conecta hoy con ese hilo?", "\(contextHint). In che modo oggi si collega a quel filo?", "\(contextHint)。今天和这条线索有什么联系？", "\(contextHint). आज उस धागे से कैसे जुड़ता है?", "\(contextHint)。今日という日はその流れとどうつながっていますか？"),
                L(language, "What feeling stayed with you the longest today?", "오늘 가장 오래 남아 있던 감정은 무엇이었나요?", "Quel sentiment est resté avec vous le plus longtemps aujourd’hui ?", "¿Qué sentimiento te acompañó durante más tiempo hoy?", "Quale emozione è rimasta con te più a lungo oggi?", "今天哪种感受停留得最久？", "आज कौन-सी भावना सबसे लंबे समय तक आपके साथ रही?", "今日いちばん長く残った気持ちは何でしたか？")
            )
        case (.dailyReflection, .memoir):
            return (
                contextHint.isEmpty
                    ? L(language, "If today became one page in your memoir, what would you call it?", "오늘이 회고록의 한 페이지가 된다면 어떤 제목을 붙이고 싶나요?", "Si aujourd’hui devenait une page de vos mémoires, quel titre lui donneriez-vous ?", "Si hoy fuera una página de tus memorias, ¿cómo la llamarías?", "Se oggi diventasse una pagina delle tue memorie, come la chiameresti?", "如果今天成为你回忆录中的一页，你会给它起什么标题？", "अगर आज आपके संस्मरण का एक पन्ना बन जाए, तो आप उसे क्या नाम देंगे?", "今日が回想録の1ページになるなら、どんな題を付けますか？")
                    : L(language, "\(contextHint). Which chapter in your life story does today extend?", "\(contextHint). 오늘은 당신의 삶 이야기에서 어떤 장을 이어가고 있나요?", "\(contextHint). Quel chapitre de votre histoire de vie cette journée prolonge-t-elle ?", "\(contextHint). ¿Qué capítulo de tu historia de vida prolonga el día de hoy?", "\(contextHint). Quale capitolo della tua storia di vita prolunga questa giornata?", "\(contextHint)。今天延续了你人生故事中的哪一章？", "\(contextHint). आज आपकी जीवन-कथा के किस अध्याय को आगे बढ़ाता है?", "\(contextHint)。今日という日は、あなたの人生物語のどの章を引き延ばしていますか？"),
                L(language, "What thread from your past reappeared in this moment?", "이 순간에 과거의 어떤 흐름이 다시 나타났나요?", "Quel fil de votre passé est réapparu dans ce moment ?", "¿Qué hilo de tu pasado reapareció en este momento?", "Quale filo del tuo passato è riemerso in questo momento?", "过去的哪条线索在这一刻再次出现了？", "आपके अतीत का कौन-सा धागा इस पल में फिर उभरा?", "この瞬間に、過去のどんな流れが再び現れましたか？")
            )
        case (.topicExplore, .aiWriter):
            return (
                L(language, "What recurring conflict keeps appearing in your story?", "당신의 이야기에서 계속 반복되는 갈등은 무엇인가요?", "Quel conflit récurrent continue d’apparaître dans votre histoire ?", "¿Qué conflicto recurrente sigue apareciendo en tu historia?", "Quale conflitto ricorrente continua ad apparire nella tua storia?", "你的故事里反复出现的冲突是什么？", "आपकी कहानी में बार-बार लौटने वाला संघर्ष क्या है?", "あなたの物語に繰り返し現れる葛藤は何ですか？"),
                L(language, "How has the way you handle it changed over time?", "그 갈등을 다루는 방식은 시간이 지나며 어떻게 달라졌나요?", "Comment votre manière d’y faire face a-t-elle changé avec le temps ?", "¿Cómo ha cambiado con el tiempo tu forma de afrontarlo?", "Come è cambiato nel tempo il tuo modo di affrontarlo?", "随着时间推移，你处理它的方式发生了什么变化？", "समय के साथ उसे संभालने का आपका तरीका कैसे बदला है?", "それに向き合うやり方は、時間とともにどう変わりましたか？")
            )
        case (.topicExplore, .diaryKeeper):
            return (
                L(language, "What pattern have you noticed in your recent reflections?", "최근 기록에서 어떤 패턴이 보이나요?", "Quel schéma avez-vous remarqué dans vos réflexions récentes ?", "¿Qué patrón has notado en tus reflexiones recientes?", "Quale schema hai notato nelle tue riflessioni recenti?", "你最近的记录中出现了什么模式？", "आपने अपनी हाल की प्रविष्टियों में कौन-सा पैटर्न देखा है?", "最近の振り返りの中で、どんなパターンに気づきましたか？"),
                L(language, "What does this pattern reveal about what matters to you?", "그 패턴은 당신에게 중요한 것이 무엇인지 어떻게 보여주나요?", "Que révèle ce schéma sur ce qui compte pour vous ?", "¿Qué revela este patrón sobre lo que te importa?", "Che cosa rivela questo schema su ciò che conta per te?", "这个模式说明了你真正重视什么？", "यह पैटर्न आपके लिए क्या महत्वपूर्ण है, उसके बारे में क्या बताता है?", "そのパターンは、あなたにとって大切なことをどう示していますか？")
            )
        case (.topicExplore, .memoir):
            return (
                L(language, "Which recurring life theme is strong enough for its own memoir chapter?", "반복되는 삶의 주제 중 회고록의 한 장이 될 만큼 강한 것은 무엇인가요?", "Quel thème récurrent de votre vie mérite à lui seul un chapitre de mémoires ?", "¿Qué tema recurrente de tu vida merece su propio capítulo de memorias?", "Quale tema ricorrente della tua vita merita un intero capitolo di memorie?", "你人生中反复出现、足以单独成章的主题是什么？", "आपके जीवन का कौन-सा बार-बार लौटने वाला विषय अपने अलग संस्मरण अध्याय के योग्य है?", "あなたの人生で繰り返されるテーマのうち、回想録の1章になるほど強いものは何ですか？"),
                L(language, "How would you introduce this chapter to someone meeting your story for the first time?", "당신의 이야기를 처음 듣는 사람에게 이 장을 어떻게 소개하고 싶나요?", "Comment présenteriez-vous ce chapitre à quelqu’un qui découvre votre histoire pour la première fois ?", "¿Cómo presentarías este capítulo a alguien que conoce tu historia por primera vez?", "Come presenteresti questo capitolo a qualcuno che incontra la tua storia per la prima volta?", "如果有人第一次听你的故事，你会如何介绍这一章？", "जो व्यक्ति आपकी कहानी पहली बार सुन रहा हो, उसे आप यह अध्याय कैसे 소개 करेंगे?", "あなたの物語に初めて触れる人に、この章をどう紹介しますか？")
            )
        case (.legacyOutline, _):
            return (
                L(language, "If you were writing the table of contents for this period of your life, what chapters would appear?", "삶의 이 시기를 목차로 쓴다면 어떤 장들이 들어갈까요?", "Si vous écriviez la table des matières de cette période de votre vie, quels chapitres y figureraient ?", "Si escribieras el índice de esta etapa de tu vida, ¿qué capítulos aparecerían?", "Se stessi scrivendo l’indice di questo periodo della tua vita, quali capitoli comparirebbero?", "如果你要为人生这段时期写目录，会有哪些章节？", "यदि आप अपने जीवन के इस दौर की विषय-सूची लिखते, तो उसमें कौन-से अध्याय होते?", "人生のこの時期を目次にするとしたら、どんな章が並びますか？"),
                L(language, "Which chapter feels most complete right now?", "지금 가장 완성된 것처럼 느껴지는 장은 무엇인가요?", "Quel chapitre vous semble le plus abouti en ce moment ?", "¿Qué capítulo se siente más completo en este momento?", "Quale capitolo ti sembra più completo in questo momento?", "此刻哪一章最像已经写完整了？", "इस समय कौन-सा अध्याय सबसे पूरा लगता है?", "今いちばん完成に近いと感じる章はどれですか？")
            )
        }
    }

    private func localizedSafetyNotes(
        contextAware: Bool,
        foundContext: Bool,
        language: ScenarioLanguage
    ) -> [String] {
        if contextAware {
            return [
                L(language, "Context-aware prompt", "맥락을 반영한 프롬프트", "Invite contextualisée", "Sugerencia con contexto", "Prompt contestuale", "结合上下文的提示", "संदर्भ-सचेत प्रॉम्प्ट", "文脈を反映したプロンプト"),
                L(language, "No fabricated personal facts", "개인 사실을 지어내지 않음", "Aucun fait personnel inventé", "Sin hechos personales inventados", "Nessun fatto personale inventato", "不捏造个人事实", "व्यक्तिगत तथ्यों की बनावट नहीं", "個人的事実を捏造しない")
            ]
        }

        return [
            foundContext
                ? L(language, "Template-based fallback prompt", "템플릿 기반 대체 프롬프트", "Invite de secours basée sur un modèle", "Sugerencia alternativa basada en plantilla", "Prompt alternativo basato su modello", "基于模板的备用提示", "टेम्पलेट-आधारित वैकल्पिक प्रॉम्प्ट", "テンプレートベースの代替プロンプト")
                : L(language, "Fallback prompt — no relevant context found", "관련 맥락이 없어 대체 프롬프트를 사용함", "Invite de secours — aucun contexte pertinent trouvé", "Sugerencia alternativa: no se encontró contexto relevante", "Prompt alternativo: nessun contesto pertinente trovato", "未找到相关上下文，使用备用提示", "कोई प्रासंगिक संदर्भ नहीं मिला, इसलिए वैकल्पिक प्रॉम्प्ट का उपयोग किया गया", "関連する文脈が見つからないため代替プロンプトを使用")
        ]
    }

    private func promptPool(
        for intent: PromptIntent,
        persona: PersonaMode,
        language: ScenarioLanguage
    ) -> [(String, String?)] {
        switch (intent, persona) {
        case (.dailyReflection, .aiWriter):
            return [
                (
                    L(language, "Imagine a scene from today that surprised you. What tension lived inside it?", "오늘 있었던 일을 장면처럼 떠올려보세요. 그 안에 어떤 긴장이 숨어 있었나요?", "Imaginez une scène d’aujourd’hui qui vous a surpris. Quelle tension y vivait ?", "Imagina una escena de hoy que te sorprendió. ¿Qué tensión había dentro de ella?", "Immagina una scena di oggi che ti ha sorpreso. Quale tensione c’era dentro?", "想象今天一个让你意外的场景。里面藏着什么张力？", "आज का वह दृश्य सोचिए जिसने आपको चौंकाया। उसके भीतर कौन-सा तनाव था?", "今日の出来事をひとつの場面として思い描いてください。そこにはどんな緊張感がありましたか？"),
                    L(language, "If you could rewrite one moment, what would change?", "한 장면만 다시 쓸 수 있다면 무엇을 바꾸고 싶나요?", "Si vous pouviez réécrire un moment, que changeriez-vous ?", "Si pudieras reescribir un momento, ¿qué cambiarías?", "Se potessi riscrivere un momento, cosa cambieresti?", "如果你能重写一个瞬间，你会改什么？", "अगर आप एक पल को फिर से लिखते, तो क्या बदलते?", "ひとつの場面を書き直せるなら、何を変えますか？")
                ),
                (
                    L(language, "What character did you play today that felt unfamiliar?", "오늘 당신이 맡았던 역할 중 낯설게 느껴진 것은 무엇이었나요?", "Quel personnage avez-vous incarné aujourd’hui et qui vous a semblé inhabituel ?", "¿Qué papel jugaste hoy que te resultó poco familiar?", "Quale ruolo hai avuto oggi che ti è sembrato insolito?", "今天你扮演了哪个让自己感到陌生的角色？", "आज आपने कौन-सी ऐसी भूमिका निभाई जो आपको अनजानी लगी?", "今日、自分でも少し見慣れなかった役割は何でしたか？"),
                    L(language, "What would happen if you leaned into that role?", "그 역할을 더 밀어붙이면 어떤 일이 벌어질까요?", "Que se passerait-il si vous alliez davantage dans ce rôle ?", "¿Qué pasaría si te inclinaras más hacia ese papel?", "Che cosa succederebbe se ti spingessi ancora di più in quel ruolo?", "如果你更深入地走进那个角色，会发生什么？", "अगर आप उस भूमिका में और गहराई से उतरें, तो क्या होगा?", "その役割をもっと押し広げてみると、何が起こりそうですか？")
                ),
                (
                    L(language, "Describe today as if it were the opening of a story. What hooks the reader?", "오늘을 이야기의 오프닝처럼 써본다면, 독자를 붙잡는 장면은 무엇인가요?", "Décrivez aujourd’hui comme l’ouverture d’une histoire. Qu’est-ce qui accroche le lecteur ?", "Describe hoy como si fuera el inicio de una historia. ¿Qué atrapa al lector?", "Descrivi oggi come l’apertura di una storia. Che cosa cattura il lettore?", "把今天写成故事的开头，哪个画面最能抓住读者？", "आज को कहानी की शुरुआत की तरह लिखें। कौन-सी बात पाठक को बाँध लेगी?", "今日を物語の冒頭として書くなら、読者を引き込むのはどの場面ですか？"),
                    nil
                )
            ]
        case (.dailyReflection, .diaryKeeper):
            return [
                (
                    L(language, "What is one moment from today worth remembering?", "오늘 하루 중 기억해두고 싶은 순간은 무엇인가요?", "Quel moment d’aujourd’hui mérite d’être retenu ?", "¿Qué momento de hoy vale la pena recordar?", "Quale momento di oggi vale la pena ricordare?", "今天最值得记住的一个瞬间是什么？", "आज का कौन-सा पल याद रखने लायक है?", "今日の中で覚えておきたい瞬間は何ですか？"),
                    L(language, "What feeling stayed with you the longest?", "가장 오래 남은 감정은 무엇이었나요?", "Quel sentiment est resté avec vous le plus longtemps ?", "¿Qué sentimiento se quedó contigo más tiempo?", "Quale emozione è rimasta con te più a lungo?", "哪种感受停留得最久？", "कौन-सी भावना सबसे देर तक आपके साथ रही?", "いちばん長く残った気持ちは何でしたか？")
                ),
                (
                    L(language, "What small thing made today different from yesterday?", "오늘을 어제와 다르게 만든 작은 일은 무엇이었나요?", "Quelle petite chose a rendu aujourd’hui différent d’hier ?", "¿Qué pequeña cosa hizo que hoy fuera distinto de ayer?", "Quale piccola cosa ha reso oggi diverso da ieri?", "是什么小事让今天和昨天不同？", "आज को कल से अलग बनाने वाली छोटी-सी बात क्या थी?", "今日を昨日と少し違う日にした小さな出来事は何でしたか？"),
                    L(language, "Why does that matter to you?", "그게 왜 당신에게 중요했나요?", "Pourquoi cela compte-t-il pour vous ?", "¿Por qué eso te importa?", "Perché conta per te?", "这件事为什么对你重要？", "वह आपके लिए क्यों मायने रखती है?", "それはなぜあなたにとって大切だったのでしょうか？")
                ),
                (
                    L(language, "If you could save one image from today, what would it be?", "오늘 하루에서 한 장면만 남긴다면 무엇을 고르겠나요?", "Si vous pouviez garder une seule image d’aujourd’hui, laquelle serait-ce ?", "Si pudieras guardar una sola imagen de hoy, ¿cuál sería?", "Se potessi conservare una sola immagine di oggi, quale sarebbe?", "如果今天只能留下一幅画面，会是哪一幕？", "अगर आज की एक ही तस्वीर बचानी हो, तो वह कौन-सी होगी?", "今日を一枚のイメージとして残すなら、どの場面ですか？"),
                    nil
                )
            ]
        case (.dailyReflection, .memoir):
            return [
                (
                    L(language, "If today became one memoir page, what title would you give it?", "오늘이 회고록의 한 페이지가 된다면 어떤 제목을 붙이고 싶나요?", "Si aujourd’hui devenait une page de vos mémoires, quel titre lui donneriez-vous ?", "Si hoy fuera una página de tus memorias, ¿qué título le pondrías?", "Se oggi diventasse una pagina delle tue memorie, che titolo le daresti?", "如果今天成为回忆录的一页，你会起什么标题？", "अगर आज आपके संस्मरण का एक पन्ना बने, तो आप उसे क्या शीर्षक देंगे?", "今日が回想録の1ページになるなら、どんな題を付けますか？"),
                    L(language, "What theme from your past surfaced again?", "과거의 어떤 주제가 다시 떠올랐나요?", "Quel thème de votre passé a refait surface ?", "¿Qué tema de tu pasado volvió a aparecer?", "Quale tema del tuo passato è riaffiorato?", "过去的什么主题再次浮现出来了？", "आपके अतीत का कौन-सा विषय फिर से उभरा?", "過去のどんなテーマが、もう一度浮かび上がってきましたか？")
                ),
                (
                    L(language, "What opening sentence would anchor today's life chapter?", "오늘이라는 삶의 장을 여는 첫 문장은 무엇일까요?", "Quelle phrase d’ouverture ancrerait le chapitre de vie d’aujourd’hui ?", "¿Qué frase inicial sostendría el capítulo de vida de hoy?", "Quale frase d’apertura darebbe inizio al capitolo di vita di oggi?", "哪一句开场白最适合今天这一章人生？", "आज के जीवन-अध्याय की शुरुआत कौन-सा वाक्य करेगा?", "今日という人生の章を支える冒頭の一文は何でしょうか？"),
                    L(language, "How does it connect to your broader story arc?", "그 문장은 더 큰 인생 이야기와 어떻게 이어지나요?", "Comment cela se relie-t-il à l’arc plus large de votre histoire ?", "¿Cómo se conecta con el arco más amplio de tu historia?", "Come si collega all’arco più ampio della tua storia?", "它如何连接到你更大的生命叙事？", "वह आपकी बड़ी जीवन-कथा से कैसे जुड़ता है?", "それはあなたのより大きな物語の流れとどうつながっていますか？")
                ),
                (
                    L(language, "What did today teach you that future-you should never forget?", "오늘은 미래의 나에게 어떤 교훈을 남겼나요?", "Qu’est-ce qu’aujourd’hui vous a appris que votre futur vous ne devrait jamais oublier ?", "¿Qué te enseñó hoy que tu yo futuro no debería olvidar?", "Che cosa ti ha insegnato oggi che il te del futuro non dovrebbe dimenticare?", "今天给了未来的你什么不该忘记的提醒？", "आज ने आपको ऐसा क्या सिखाया जिसे भविष्य का आप कभी न भूले?", "今日の出来事から、未来の自分に忘れてほしくない教訓は何ですか？"),
                    nil
                )
            ]
        case (.topicExplore, _):
            return [
                (
                    L(language, "What pattern have you noticed in your recent reflections?", "최근 기록에서 어떤 패턴이 보이나요?", "Quel schéma avez-vous remarqué dans vos réflexions récentes ?", "¿Qué patrón has notado en tus reflexiones recientes?", "Quale schema hai notato nelle tue riflessioni recenti?", "你最近的记录中出现了什么模式？", "आपने अपनी हाल की प्रविष्टियों में कौन-सा पैटर्न देखा है?", "最近の振り返りの中でどんなパターンに気づきましたか？"),
                    L(language, "What does this pattern reveal about what matters to you?", "그 패턴은 당신에게 중요한 것이 무엇인지 어떻게 보여주나요?", "Que révèle ce schéma sur ce qui compte pour vous ?", "¿Qué revela este patrón sobre lo que te importa?", "Che cosa rivela questo schema su ciò che conta per te?", "这个模式说明了你真正重视什么？", "यह पैटर्न आपके लिए क्या महत्वपूर्ण है, उसके बारे में क्या बताता है?", "そのパターンは、あなたにとって大切なことを何と伝えていますか？")
                ),
                (
                    L(language, "Which memory keeps returning when you least expect it?", "예상하지 못한 순간마다 다시 떠오르는 기억은 무엇인가요?", "Quel souvenir revient quand vous vous y attendez le moins ?", "¿Qué recuerdo vuelve cuando menos lo esperas?", "Quale ricordo ritorna quando meno te lo aspetti?", "哪段记忆总会在你没想到的时候回来？", "कौन-सी याद तब लौट आती है जब आप उसकी उम्मीद नहीं करते?", "思いがけない時にふと戻ってくる記憶は何ですか？"),
                    nil
                )
            ]
        case (.legacyOutline, _):
            return [
                (
                    L(language, "If you were writing the table of contents for this period, what chapters would appear?", "이 시기를 목차로 쓴다면 어떤 장들이 들어갈까요?", "Si vous écriviez la table des matières de cette période, quels chapitres apparaîtraient ?", "Si escribieras el índice de este periodo, ¿qué capítulos aparecerían?", "Se stessi scrivendo l’indice di questo periodo, quali capitoli comparirebbero?", "如果为这段时期写目录，会出现哪些章节？", "अगर आप इस दौर की विषय-सूची लिखें, तो कौन-से अध्याय दिखेंगे?", "この時期を目次にするなら、どんな章が並びますか？"),
                    L(language, "Which chapter feels most complete?", "가장 완성된 것처럼 느껴지는 장은 무엇인가요?", "Quel chapitre vous semble le plus abouti ?", "¿Qué capítulo se siente más completo?", "Quale capitolo ti sembra più completo?", "哪一章最像已经完成了？", "कौन-सा अध्याय सबसे अधिक पूरा लगता है?", "いちばん完成に近いと感じる章はどれですか？")
                ),
                (
                    L(language, "What title would you give the story of the last year?", "지난 1년의 이야기에 어떤 제목을 붙이고 싶나요?", "Quel titre donneriez-vous à l’histoire de l’année écoulée ?", "¿Qué título le pondrías a la historia del último año?", "Che titolo daresti alla storia dell’ultimo anno?", "你会给过去一年的故事起什么标题？", "पिछले एक साल की कहानी को आप क्या शीर्षक देंगे?", "この1年の物語に、どんな題名を付けますか？"),
                    nil
                )
            ]
        }
    }
}
