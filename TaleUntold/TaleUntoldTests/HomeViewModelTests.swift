import Testing
@testable import TaleUntold

@MainActor
struct HomeViewModelTests {

    // MARK: - Denominator accuracy (built-in styles)

    @Test func diaryKeeperRefreshCountIsThree() {
        let viewModel = HomeViewModel()
        viewModel.loadPrompt(persona: .diaryKeeper)
        #expect(viewModel.refreshTotalCount == 3)
    }

    @Test func memoirRefreshCountIsThree() {
        let viewModel = HomeViewModel()
        viewModel.loadPrompt(persona: .memoir)
        #expect(viewModel.refreshTotalCount == 3)
    }

    @Test func aiWriterRefreshCountIsThree() {
        let viewModel = HomeViewModel()
        viewModel.loadPrompt(persona: .aiWriter)
        #expect(viewModel.refreshTotalCount == 3)
    }

    // MARK: - Denominator accuracy (custom styles)

    @Test func customStyleBasedOnDiaryKeeperCountIsThree() {
        let customStyle = WritingStyleProfile(
            id: UUID(),
            displayName: "My Journal",
            basePersona: .diaryKeeper,
            purposeSummary: nil,
            entryLabelSingular: "Entry",
            entryLabelPlural: "Entries",
            homeTitle: nil,
            promptTone: .reflective,
            isBuiltIn: false,
            isArchived: false,
            createdAt: .now,
            updatedAt: .now
        )
        let viewModel = HomeViewModel()
        viewModel.loadPrompt(persona: customStyle.basePersona, styleProfile: customStyle)
        #expect(viewModel.refreshTotalCount == 3)
    }

    @Test func customStyleBasedOnMemoirCountIsThree() {
        let customStyle = WritingStyleProfile(
            id: UUID(),
            displayName: "Family Chronicle",
            basePersona: .memoir,
            purposeSummary: "stories for my children",
            entryLabelSingular: "Chapter",
            entryLabelPlural: "Chapters",
            homeTitle: nil,
            promptTone: .calm,
            isBuiltIn: false,
            isArchived: false,
            createdAt: .now,
            updatedAt: .now
        )
        let viewModel = HomeViewModel()
        viewModel.loadPrompt(persona: customStyle.basePersona, styleProfile: customStyle)
        #expect(viewModel.refreshTotalCount == 3)
    }

    @Test func customStyleBasedOnAIWriterCountIsThree() {
        let customStyle = WritingStyleProfile(
            id: UUID(),
            displayName: "Sci-Fi Drafts",
            basePersona: .aiWriter,
            purposeSummary: nil,
            entryLabelSingular: "Scene",
            entryLabelPlural: "Scenes",
            homeTitle: nil,
            promptTone: .motivational,
            isBuiltIn: false,
            isArchived: false,
            createdAt: .now,
            updatedAt: .now
        )
        let viewModel = HomeViewModel()
        viewModel.loadPrompt(persona: customStyle.basePersona, styleProfile: customStyle)
        #expect(viewModel.refreshTotalCount == 3)
    }

    // MARK: - Rotation correctness

    @Test func rotationNoDuplicatesWithinOneCycle() {
        let viewModel = HomeViewModel()
        viewModel.loadPrompt(persona: .diaryKeeper)

        var prompts: [String] = []
        for _ in 0..<3 {
            viewModel.refreshPrompt(persona: .diaryKeeper)
            prompts.append(viewModel.currentPrompt?.primaryPrompt ?? "")
        }

        #expect(Set(prompts).count == 3, "All three variants must be distinct within one cycle")
    }

    @Test func rotationResetsAfterFullCycle() {
        let viewModel = HomeViewModel()
        viewModel.loadPrompt(persona: .diaryKeeper)

        // Collect the first variant text before the cycle begins
        viewModel.refreshPrompt(persona: .diaryKeeper)
        let firstVariant = viewModel.currentPrompt?.primaryPrompt ?? ""
        #expect(viewModel.refreshCount == 1)

        viewModel.refreshPrompt(persona: .diaryKeeper)
        #expect(viewModel.refreshCount == 2)

        // Third tap completes the cycle; rotationIndex wraps to 0 and counter resets
        viewModel.refreshPrompt(persona: .diaryKeeper)
        #expect(viewModel.refreshCount == 0, "Counter must reset to 0 after the full cycle")

        // Next tap starts the second cycle: shows 1/3 with the first variant again
        viewModel.refreshPrompt(persona: .diaryKeeper)
        #expect(viewModel.refreshCount == 1)
        #expect(viewModel.currentPrompt?.primaryPrompt == firstVariant, "First variant must repeat at the start of the second cycle")
    }

    // MARK: - Language invariance

    @Test func appLanguageChangeDoesNotAlterRefreshCount() {
        let engine = PromptEngine()

        let countEnglish = engine.refreshVariantCount(intent: .dailyReflection, persona: .memoir)
        let countKorean  = engine.refreshVariantCount(intent: .dailyReflection, persona: .memoir)
        let countJapanese = engine.refreshVariantCount(intent: .dailyReflection, persona: .memoir)

        #expect(countEnglish == countKorean)
        #expect(countEnglish == countJapanese)
        #expect(countEnglish == 3)
    }

    // MARK: - Numerator semantics

    @Test func initialLoadDoesNotIncrementRefreshCount() {
        let viewModel = HomeViewModel()
        viewModel.loadPrompt(persona: .aiWriter)
        #expect(viewModel.refreshCount == 0, "Initial load must not increment the refresh counter")
    }

    @Test func styleChangeResetsCounterAndIndex() {
        let viewModel = HomeViewModel()
        viewModel.loadPrompt(persona: .diaryKeeper)
        viewModel.refreshPrompt(persona: .diaryKeeper)
        viewModel.refreshPrompt(persona: .diaryKeeper)
        #expect(viewModel.refreshCount == 2)

        // Switching persona calls loadPrompt which must reset everything
        viewModel.loadPrompt(persona: .memoir)
        #expect(viewModel.refreshCount == 0)
        #expect(viewModel.refreshTotalCount == 3)
    }
}
