import Foundation

@MainActor
protocol RetrievalServiceProtocol {
    func search(query: String, topK: Int) -> [RetrievalResult]
}

@MainActor
final class RetrievalService {
    private let momentRepo: MomentRepository
    private let settings: SettingsRepository
    private let embedding: EmbeddingService

    /// Cosine similarity below which candidates are excluded (0–1 scale).
    private static let similarityThreshold: Double = 0.35
    /// Maximum candidate age — 720 days (≈ 24 months).
    private static let maxAgeSeconds: TimeInterval = 720 * 24 * 3600
    init(
        momentRepo: MomentRepository = MomentRepository(),
        settings: SettingsRepository = SettingsRepository(),
        embedding: EmbeddingService = .shared
    ) {
        self.momentRepo = momentRepo
        self.settings = settings
        self.embedding = embedding
    }

    func search(query: String, topK: Int = 5) -> [RetrievalResult] {
        guard !settings.isEmbeddingReindexRequired else { return [] }

        let queryVector = embedding.embed(text: query)

        let candidates = momentRepo.fetchRetrievalCandidates(
            modelId: settings.activeEmbeddingModelId,
            dimension: settings.activeEmbeddingDimension,
            embeddingVersion: settings.activeEmbeddingVersion
        )

        let now = Date()
        let maxAge: TimeInterval = Self.maxAgeSeconds

        var scored: [(LifeMoment, Double)] = []

        for moment in candidates {
            guard let embData = moment.embedding?.vectorData else { continue }
            let momentVector = embedding.dataToVector(embData)

            guard momentVector.count == queryVector.count else { continue }

            let similarity = Double(embedding.cosineSimilarity(queryVector, momentVector))

            let age = now.timeIntervalSince(moment.createdAt ?? now)
            let recencyBoost = max(0, 1.0 - (age / maxAge))

            let finalScore = 0.80 * similarity + 0.20 * recencyBoost
            scored.append((moment, finalScore))
        }

        scored.sort { $0.1 > $1.1 }

        let threshold = Self.similarityThreshold
        let results = scored.prefix(topK).compactMap { (moment, score) -> RetrievalResult? in
            guard score >= threshold else { return nil }
            let reason = generateReason(moment: moment, score: score, query: query, now: now)
            return RetrievalResult(moment: moment, score: score, reason: reason)
        }

        return results
    }

    private func generateReason(moment: LifeMoment, score: Double, query: String, now: Date) -> RelevanceReason {
        let content = (moment.content ?? "").lowercased()
        let queryWords = Set(SearchTextTokenizer.tokens(in: query))
        let contentWords = Set(SearchTextTokenizer.tokens(in: content))
        let overlap = queryWords.intersection(contentWords)

        if overlap.count >= 2 {
            return RelevanceReason(
                type: .phraseOverlap,
                text: localizedReasonText(for: .phraseOverlap)
            )
        }

        let age = now.timeIntervalSince(moment.createdAt ?? now)
        if age < 7 * 24 * 3600 {
            return RelevanceReason(type: .time, text: localizedReasonText(for: .time))
        }

        return RelevanceReason(type: .theme, text: localizedReasonText(for: .theme))
    }

    private func localizedReasonText(for type: RelevanceReason.ReasonType) -> String {
        switch type {
        case .phraseOverlap:
            return LC(
                "Shares key phrases with your query",
                "검색어와 핵심 표현이 겹칩니다",
                "Partage des expressions clés avec votre recherche",
                "Comparte frases clave con tu búsqueda",
                "Condivide frasi chiave con la tua ricerca",
                "与搜索词共享关键短语",
                "आपकी खोज के मुख्य वाक्यांशों से मेल खाता है",
                "検索語の重要な表現と重なっています"
            )
        case .time:
            return LC(
                "A recent reflection from this week",
                "이번 주의 최근 기록입니다",
                "Une réflexion récente de cette semaine",
                "Una reflexión reciente de esta semana",
                "Una riflessione recente di questa settimana",
                "这是本周的一条近期记录",
                "यह इस सप्ताह की हाल की प्रविष्टि है",
                "今週の最近の記録です"
            )
        case .theme, .mixed:
            return LC(
                "Thematically connected to your search",
                "검색 주제와 관련된 기록입니다",
                "Lié au thème de votre recherche",
                "Relacionado con el tema de tu búsqueda",
                "Collegato al tema della tua ricerca",
                "与搜索主题相关",
                "यह आपकी खोज के विषय से जुड़ा है",
                "検索テーマに関連しています"
            )
        }
    }
}

extension RetrievalService: RetrievalServiceProtocol {}
