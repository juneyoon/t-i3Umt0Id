import Testing
@testable import TaleUntold

@MainActor
struct LocalizationRegressionTests {

    @Test func builtInWritingStyleUsesLocalizedLabels() {
        let previousLanguage = AppLanguageStore.current
        defer { AppLanguageStore.persist(previousLanguage) }

        AppLanguageStore.persist(.japanese)

        let profile = WritingStyleProfile.builtIn(for: .memoir)

        #expect(profile.localizedDisplayName == "回想録")
        #expect(profile.localizedEntryLabelSingular == "章")
        #expect(profile.localizedHomeTitle == "あなたの物語を、あなた自身の言葉で。")
    }

    @Test func promptEngineRefreshPromptFollowsSelectedLanguage() {
        let engine = PromptEngine()

        let output = engine.refreshPrompt(intent: .dailyReflection, persona: .aiWriter, language: .japanese)

        #expect(output.primaryPrompt.contains("今日") || output.primaryPrompt.contains("物語") || output.primaryPrompt.contains("場面"))
        #expect(output.optionalFollowUp == nil || output.optionalFollowUp?.contains("？") == true || output.optionalFollowUp?.contains("何") == true)
    }

    // MARK: - Home refresh pool 8-language coverage

    @Test func allBuiltInRefreshPrimaryPromptsNonEmptyInAllLanguages() {
        let engine = PromptEngine()
        for language in ScenarioLanguage.allCases {
            for persona in PersonaMode.allCases {
                let pool = engine.orderedRefreshPool(
                    intent: .dailyReflection,
                    persona: persona,
                    styleProfile: nil,
                    language: language
                )
                for (idx, prompt) in pool.enumerated() {
                    #expect(
                        !prompt.primaryPrompt.isEmpty,
                        "Primary prompt for \(persona) variant \(idx) is empty in \(language)"
                    )
                }
            }
        }
    }

    @Test func allBuiltInRefreshFollowUpPromptsNonEmptyWhereExpected() {
        let engine = PromptEngine()
        // Variants 0 and 1 for every built-in persona have a follow-up; variant 2 does not.
        let variantsWithFollowUp = 0...1
        for language in ScenarioLanguage.allCases {
            for persona in PersonaMode.allCases {
                let pool = engine.orderedRefreshPool(
                    intent: .dailyReflection,
                    persona: persona,
                    styleProfile: nil,
                    language: language
                )
                for idx in variantsWithFollowUp {
                    let followUp = pool[idx].optionalFollowUp
                    #expect(
                        followUp != nil && !(followUp?.isEmpty ?? true),
                        "Follow-up for \(persona) variant \(idx) is missing or empty in \(language)"
                    )
                }
                // Variant 2 must have no follow-up
                #expect(
                    pool[2].optionalFollowUp == nil,
                    "Variant 2 for \(persona) should have no follow-up in \(language)"
                )
            }
        }
    }

    @Test func composerDefaultTitleIsLocalized() {
        let previousLanguage = AppLanguageStore.current
        defer { AppLanguageStore.persist(previousLanguage) }

        AppLanguageStore.persist(.french)

        let viewModel = ComposerViewModel()

        #expect(viewModel.generatedTitle == "Entrée sans titre")
    }
}
