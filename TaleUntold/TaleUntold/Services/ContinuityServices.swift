import Foundation

@MainActor
protocol ContinuityServiceProtocol {
    func relatedMoments(for draft: DraftContext, limit: Int) async -> [RelatedMoment]
}

@MainActor
protocol ReflectionDeltaServiceProtocol {
    func makeDeltaPrompt(for draft: DraftContext, relatedMoments: [RelatedMoment]) async -> DeltaPromptOutput?
}

@MainActor
protocol RecommendationExplanationServiceProtocol {
    func explain(_ relatedMoment: RelatedMoment) -> ExplanationText
}

@MainActor
final class ContinuityService: ContinuityServiceProtocol {
    private let retrievalService: RetrievalServiceProtocol
    private let minimumScoreThreshold: Double

    init(
        retrievalService: RetrievalServiceProtocol? = nil,
        minimumScoreThreshold: Double = 0.35
    ) {
        self.retrievalService = retrievalService ?? RetrievalService()
        self.minimumScoreThreshold = minimumScoreThreshold
    }

    func relatedMoments(for draft: DraftContext, limit: Int) async -> [RelatedMoment] {
        let query = makeQuery(from: draft)
        guard !query.isEmpty else { return [] }

        let candidates = retrievalService.search(query: query, topK: max(limit, 1))
        return candidates.compactMap { candidate in
            guard candidate.score >= minimumScoreThreshold else { return nil }
            guard let momentID = candidate.moment.id else { return nil }

            let snippet = buildSnippet(from: candidate.moment.content)
            let title = candidate.moment.title
            let signals = inferSignals(candidate: candidate, draft: draft)

            return RelatedMoment(
                momentID: momentID,
                title: title,
                snippet: snippet,
                score: candidate.score,
                matchedSignals: signals
            )
        }
    }

    private func makeQuery(from draft: DraftContext) -> String {
        let composed = [draft.title ?? "", draft.draftText]
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return String(composed.prefix(500))
    }

    private func buildSnippet(from content: String?) -> String {
        let trimmed = InlineImageContent.strippingTokens(from: content ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return LC("No preview available.", "미리보기가 없습니다.", "Aucun aperçu disponible.", "No hay vista previa disponible.", "Nessuna anteprima disponibile.", "暂无预览。", "कोई पूर्वावलोकन उपलब्ध नहीं है।", "プレビューはありません。") }
        return String(trimmed.prefix(140))
    }

    private func inferSignals(candidate: RetrievalResult, draft: DraftContext) -> [MatchSignal] {
        var signals: [MatchSignal] = [.semantic]

        if let draftStyleID = draft.writingStyleID,
           candidate.moment.writingStyleID == draftStyleID {
            signals.append(.styleMatch)
        }

        if let createdAt = candidate.moment.createdAt,
           Date().timeIntervalSince(createdAt) <= 14 * 24 * 3600 {
            signals.append(.temporalProximity)
        }

        return signals
    }
}

@MainActor
final class ReflectionDeltaService: ReflectionDeltaServiceProtocol {
    func makeDeltaPrompt(for draft: DraftContext, relatedMoments: [RelatedMoment]) async -> DeltaPromptOutput? {
        guard let anchor = relatedMoments.first else { return nil }
        let subject = (anchor.title ?? LC("a past moment", "지난 기록", "un moment passé", "un momento pasado", "un momento passato", "过去的片段", "बीता हुआ पल", "過去の記録")).trimmingCharacters(in: .whitespacesAndNewlines)

        let primaryPrompt = LC("Compared with \(subject), what feels different in your current perspective?", "\(subject)와 비교했을 때, 지금의 시선에서 달라진 점은 무엇인가요?", "Par rapport à \(subject), qu’est-ce qui vous semble différent dans votre perspective actuelle ?", "En comparación con \(subject), ¿qué se siente diferente en tu perspectiva actual?", "Rispetto a \(subject), cosa senti di diverso nella tua prospettiva attuale?", "和\(subject)相比，你现在的视角有什么不同？", "\(subject) की तुलना में, आपकी वर्तमान दृष्टि में क्या अलग महसूस होता है?", "\(subject)と比べて、今の視点で変わったと感じることは何ですか？")

        return DeltaPromptOutput(
            headline: LC("Notice what changed", "달라진 점 살펴보기", "Observer ce qui a changé", "Observa lo que cambió", "Nota cosa è cambiato", "看看发生了什么变化", "क्या बदला है, इस पर ध्यान दें", "変化に気づく"),
            primaryPrompt: String(primaryPrompt.prefix(180)),
            followUpPrompt: LC("What does this change say about what you need next?", "이 변화는 지금 당신에게 무엇이 필요한지 무엇을 말해주나요?", "Que dit ce changement de ce dont vous avez besoin maintenant ?", "¿Qué dice este cambio sobre lo que necesitas ahora?", "Cosa dice questo cambiamento su ciò di cui hai bisogno adesso?", "这种变化说明你接下来真正需要什么？", "यह बदलाव आपको अगली ज़रूरत के बारे में क्या बताता है?", "この変化は、今あなたに必要なものについて何を教えてくれますか？")
        )
    }
}

@MainActor
final class RecommendationExplanationService: RecommendationExplanationServiceProtocol {
    func explain(_ relatedMoment: RelatedMoment) -> ExplanationText {
        let shortReason = shortReasonText(for: relatedMoment.matchedSignals)
        let detailReason = detailReasonText(for: relatedMoment)
        return ExplanationText(shortReason: shortReason, detailReason: detailReason)
    }

    private func shortReasonText(for signals: [MatchSignal]) -> String {
        if signals.contains(.temporalProximity) {
            return LC("It is close in time to what you are writing now.", "지금 쓰는 내용과 시기가 가깝습니다.", "Ce moment est proche dans le temps de ce que vous écrivez maintenant.", "Está cerca en el tiempo de lo que estás escribiendo ahora.", "È vicino nel tempo a ciò che stai scrivendo ora.", "它与你现在写的内容在时间上很接近。", "यह उस समय के काफ़ी करीब है जिसके बारे में आप अभी लिख रहे हैं।", "今書いている内容と時間的に近い記録です。")
        }
        return LC("It is semantically similar to your current writing.", "지금 쓰는 내용과 의미적으로 비슷합니다.", "C’est sémantiquement proche de ce que vous écrivez actuellement.", "Es semánticamente similar a lo que estás escribiendo ahora.", "È semanticamente simile a ciò che stai scrivendo ora.", "它在语义上与你当前的文字相似。", "यह आपकी वर्तमान लेखन सामग्री से अर्थ की दृष्टि से मिलता-जुलता है।", "今書いている内容と意味的に近い記録です。")
    }

    private func detailReasonText(for relatedMoment: RelatedMoment) -> String {
        let signalLabels = relatedMoment.matchedSignals.map { signal in
            switch signal {
            case .semantic: return LC("meaning similarity", "의미 유사도", "similarité de sens", "similitud de significado", "somiglianza di significato", "语义相似", "अर्थ समानता", "意味の近さ")
            case .styleMatch: return LC("writing style match", "글쓰기 스타일 일치", "correspondance de style d’écriture", "coincidencia de estilo de escritura", "corrispondenza dello stile di scrittura", "写作风格匹配", "लेखन शैली मिलान", "文体の一致")
            case .temporalProximity: return LC("recent timing", "최근 시기", "proximité temporelle", "cercanía temporal", "vicinanza temporale", "时间接近", "समय की निकटता", "時間の近さ")
            }
        }.joined(separator: ", ")

        let scoreText = String(format: "%.2f", relatedMoment.score)
        return "\(LC("Signals", "신호", "Signaux", "Señales", "Segnali", "信号", "संकेत", "シグナル")): \(signalLabels). \(LC("Relevance score", "관련도 점수", "Score de pertinence", "Puntuación de relevancia", "Punteggio di rilevanza", "相关度分数", "प्रासंगिकता स्कोर", "関連度スコア")): \(scoreText)."
    }
}
