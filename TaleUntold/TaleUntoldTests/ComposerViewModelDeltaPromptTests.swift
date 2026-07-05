import Testing
import Foundation
@testable import TaleUntold

@MainActor
struct ComposerViewModelDeltaPromptTests {
    @Test func deltaPromptVisibilityRequiresPolicyConditions() {
        let persistence = PersistenceController(inMemory: true)
        let telemetry = TelemetryRepository(persistence: persistence)
        let viewModel = ComposerViewModel(telemetry: telemetry)

        viewModel.content = String(repeating: "a", count: 48)
        viewModel.relatedMoments = [
            RelatedMoment(
                momentID: UUID(),
                title: "Anchor",
                snippet: "Snippet",
                score: 0.71,
                matchedSignals: [.semantic]
            )
        ]
        viewModel.deltaPrompt = DeltaPromptOutput(
            headline: "Notice what changed",
            primaryPrompt: "Compared with your earlier entry, what perspective shifted most this week?",
            followUpPrompt: nil
        )

        #expect(viewModel.shouldShowDeltaPrompt)

        viewModel.content = "short draft"
        #expect(!viewModel.shouldShowDeltaPrompt)
    }

    @Test func applyingDeltaPromptAppendsContentAndTracksTelemetry() {
        let persistence = PersistenceController(inMemory: true)
        let telemetry = TelemetryRepository(persistence: persistence)
        let viewModel = ComposerViewModel(telemetry: telemetry)

        viewModel.content = String(repeating: "b", count: 60)
        viewModel.relatedMoments = [
            RelatedMoment(
                momentID: UUID(),
                title: "Anchor",
                snippet: "Snippet",
                score: 0.82,
                matchedSignals: [.semantic, .temporalProximity]
            )
        ]
        viewModel.deltaPrompt = DeltaPromptOutput(
            headline: "Notice what changed",
            primaryPrompt: "What changed in how you respond to stress now?",
            followUpPrompt: "Which new boundary helped most?"
        )

        viewModel.applyDeltaPromptToDraft()

        #expect(viewModel.content.contains("What changed in how you respond to stress now?"))
        #expect(telemetry.getCount(key: "delta_prompt_applied") == 1)
    }
}
