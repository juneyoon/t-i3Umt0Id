import Testing
import CoreData
@testable import TaleUntold

@MainActor
struct ContinuityServicesTests {
    @Test func continuityServiceReturnsRelatedMomentsWithSignals() async throws {
        let persistence = PersistenceController(inMemory: true)
        let momentRepo = MomentRepository(persistence: persistence)
        let embedding = EmbeddingService.shared

        let matchingStyleID = UUID()
        let target = try momentRepo.create(
            content: "I felt grounded during my morning walk by the river.",
            title: "Morning walk reflection",
            writingStyleID: matchingStyleID
        )
        try attachEmbedding(to: target, with: embedding, in: persistence.container.viewContext)

        let stubRetrieval = StubRetrievalService(results: [
            RetrievalResult(
                moment: target,
                score: 0.88,
                reason: RelevanceReason(type: .theme, text: "Thematically connected")
            )
        ])
        let service = ContinuityService(retrievalService: stubRetrieval, minimumScoreThreshold: 0.0)

        let draft = DraftContext(
            title: "Calm walk day",
            draftText: "My morning walk helped me feel calm and grounded.",
            persona: .diaryKeeper,
            writingStyleID: matchingStyleID
        )

        let related = await service.relatedMoments(for: draft, limit: 3)

        #expect(related.count == 1)
        #expect(related.first?.momentID == target.id)
        #expect(related.first?.matchedSignals.contains(.semantic) == true)
        #expect(related.first?.matchedSignals.contains(.temporalProximity) == true)
    }

    @Test func reflectionDeltaServiceBuildsPromptFromTopRelatedMoment() async {
        let service = ReflectionDeltaService()
        let output = await service.makeDeltaPrompt(
            for: DraftContext(
                title: nil,
                draftText: "I am changing how I handle stress.",
                persona: .diaryKeeper,
                writingStyleID: nil
            ),
            relatedMoments: [
                RelatedMoment(
                    momentID: UUID(),
                    title: "Last month stress pattern",
                    snippet: "I snapped too quickly in meetings.",
                    score: 0.83,
                    matchedSignals: [.semantic]
                )
            ]
        )

        #expect(output != nil)
        #expect(output?.headline == "Notice what changed")
        #expect(output?.primaryPrompt.contains("Last month stress pattern") == true)
    }

    @Test func recommendationExplanationServiceIncludesScoreAndSignals() {
        let service = RecommendationExplanationService()
        let explanation = service.explain(
            RelatedMoment(
                momentID: UUID(),
                title: "Team reflection",
                snippet: "I felt more patient today.",
                score: 0.74,
                matchedSignals: [.semantic, .temporalProximity]
            )
        )

        #expect(explanation.shortReason.contains("time") == true || explanation.shortReason.contains("similar") == true)
        #expect(explanation.detailReason?.contains("Relevance score") == true)
    }

    private func attachEmbedding(
        to moment: LifeMoment,
        with embedding: EmbeddingService,
        in context: NSManagedObjectContext
    ) throws {
        let vector = embedding.embed(text: moment.content ?? "")
        let emb = MemoryEmbedding(context: context)
        emb.id = UUID()
        emb.vectorData = embedding.vectorToData(vector)
        emb.modelId = "embed-small-v1"
        emb.dimension = 384
        emb.createdAt = Date()
        moment.embedding = emb
        try context.save()
    }

    @MainActor
    private final class StubRetrievalService: RetrievalServiceProtocol {
        private let results: [RetrievalResult]

        init(results: [RetrievalResult]) {
            self.results = results
        }

        func search(query: String, topK: Int) -> [RetrievalResult] {
            Array(results.prefix(max(topK, 0)))
        }
    }
}
