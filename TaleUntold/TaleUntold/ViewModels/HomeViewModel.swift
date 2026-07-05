import SwiftUI
import CoreData

@MainActor
@Observable
final class HomeViewModel {
    var currentPrompt: PromptOutput?
    var isLoading = false
    var showComposer = false
    var sessionRefreshCount = 0
    var refreshTotalCount: Int = 0

    private let promptEngine: PromptEngine
    private let telemetry: TelemetryRepository
    private var rotationIndex: Int = 0

    var refreshCount: Int {
        sessionRefreshCount
    }

    init(
        promptEngine: PromptEngine? = nil,
        telemetry: TelemetryRepository? = nil
    ) {
        self.promptEngine = promptEngine ?? PromptEngine()
        self.telemetry = telemetry ?? TelemetryRepository()
    }

    func loadPrompt(
        intent: PromptIntent = .dailyReflection,
        persona: PersonaMode,
        styleProfile: WritingStyleProfile? = nil,
        language: ScenarioLanguage = .english
    ) {
        isLoading = true
        rotationIndex = 0
        sessionRefreshCount = 0
        refreshTotalCount = promptEngine.refreshVariantCount(intent: intent, persona: persona)
        currentPrompt = promptEngine.generatePrompt(intent: intent, persona: persona, styleProfile: styleProfile, language: language)
        isLoading = false
        telemetry.increment(key: "prompt_displayed")
    }

    func refreshPrompt(
        intent: PromptIntent = .dailyReflection,
        persona: PersonaMode,
        styleProfile: WritingStyleProfile? = nil,
        language: ScenarioLanguage = .english
    ) {
        guard refreshTotalCount > 0 else { return }
        let pool = promptEngine.orderedRefreshPool(intent: intent, persona: persona, styleProfile: styleProfile, language: language)
        guard rotationIndex < pool.count else { return }
        currentPrompt = pool[rotationIndex]
        // nextIndex wraps to 0 when the full cycle is complete.
        // Keep the counter at refreshTotalCount ("3/3") so the user sees cycle completion,
        // then the next tap resets to 1/3. This matches test case 8 in the developer guide.
        let nextIndex = (rotationIndex + 1) % refreshTotalCount
        sessionRefreshCount = nextIndex == 0 ? refreshTotalCount : nextIndex
        rotationIndex = nextIndex
        telemetry.increment(key: "prompt_displayed")
    }
}
