import SwiftUI

@MainActor
@Observable
final class DiscoverViewModel {
    var query: String = ""
    var results: [RetrievalResult] = []
    var allMoments: [LifeMoment] = []
    var isSearching = false
    var hasSearched = false
    var isLoadingAll = false

    private let retrieval: RetrievalService
    private let telemetry: TelemetryRepository
    private let momentRepo: MomentRepository

    init(
        retrieval: RetrievalService? = nil,
        telemetry: TelemetryRepository? = nil,
        momentRepo: MomentRepository? = nil
    ) {
        self.retrieval = retrieval ?? RetrievalService()
        self.telemetry = telemetry ?? TelemetryRepository()
        self.momentRepo = momentRepo ?? MomentRepository()
    }

    func loadAllMoments() {
        isLoadingAll = true
        // Fetch with a reasonable limit for performance, sorted by latest
        allMoments = momentRepo.fetchTimeline(limit: 100)
        isLoadingAll = false
    }

    func search() async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        isSearching = true

        let searchResults = retrieval.search(query: trimmed)

        results = searchResults
        telemetry.increment(key: "retrieval_query")
        hasSearched = true
        isSearching = false
    }

    func suggestedQueries(for persona: PersonaMode) -> [String] {
        switch persona {
        case .aiWriter:
            return [
                "Find similar conflicts from last month",
                "Scenes with tension and surprise",
                "Characters I've written about",
            ]
        case .diaryKeeper:
            return [
                "Moments when I felt calm this week",
                "Gratitude entries from this month",
                "Times I felt challenged",
            ]
        case .memoir:
            return [
                "Moments that changed how I see myself",
                "Entries that belong in the same life chapter",
                "Turning points that shaped my perspective",
            ]
        }
    }
}
