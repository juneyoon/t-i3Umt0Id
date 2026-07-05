import Testing
@testable import TaleUntold

@MainActor
struct TelemetryRepositoryTests {

    @Test func scriptLatencySummaryEstimatesP95Bucket() {
        let persistence = PersistenceController(inMemory: true)
        let repo = TelemetryRepository(persistence: persistence)

        for _ in 0..<94 {
            repo.increment(key: "script_export_lt700ms")
        }
        for _ in 0..<6 {
            repo.increment(key: "script_export_ge1500ms")
        }

        let summary = repo.scriptLatencySummary(eventPrefix: "script_export")

        #expect(summary.totalSamples == 100)
        #expect(summary.estimatedP95Bucket == "ge1500ms")
        #expect(summary.buckets["lt700ms"] == 94)
    }
}
