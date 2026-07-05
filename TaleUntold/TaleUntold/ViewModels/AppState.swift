import SwiftUI
import Combine
import os

@MainActor
@Observable
final class AppState {
    var hasCompletedOnboarding: Bool
    var personaMode: PersonaMode
    var appTheme: AppTheme
    var scenarioLanguage: ScenarioLanguage
    var currentTab: AppTab = .home

    // Writing style
    var writingStyles: [WritingStyleProfile] = []
    var activeWritingStyle: WritingStyleProfile

    let vault: VaultService
    let settings: SettingsRepository
    let telemetry: TelemetryRepository
    private let styleRepository: WritingStyleProfileRepository
    private static let logger = Logger(subsystem: "com.taleuntold.app", category: "AppState")

    init(
        settings: SettingsRepository = SettingsRepository(),
        telemetry: TelemetryRepository = TelemetryRepository(),
        styleRepository: WritingStyleProfileRepository = CoreDataWritingStyleProfileRepository()
    ) {
        self.settings = settings
        self.telemetry = telemetry
        self.styleRepository = styleRepository
        self.vault = VaultService(settings: settings)
        self.hasCompletedOnboarding = settings.hasCompletedOnboarding
        self.personaMode = settings.personaMode
        self.appTheme = settings.appTheme
        self.scenarioLanguage = settings.scenarioLanguage
        self.activeWritingStyle = WritingStyleProfile.builtIn(for: settings.personaMode)
        bootstrap()
    }

    func bootstrap() {
        settings.bootstrapDefaults()

        // Seed built-in writing style profiles
        styleRepository.bootstrapDefaults()

        // Load all profiles
        do {
            writingStyles = try styleRepository.fetchAllProfiles(includeArchived: false)
        } catch {
            Self.logger.error("Failed to load writing styles: \(error.localizedDescription)")
            writingStyles = [.builtInAIWriter, .builtInDiaryKeeper, .builtInMemoir]
        }

        // Resolve active style
        let resolvedStyle = resolveActiveStyle()
        activeWritingStyle = resolvedStyle
        settings.activeWritingStyleID = resolvedStyle.id
        personaMode = resolvedStyle.basePersona

        // Sync remaining settings
        hasCompletedOnboarding = settings.hasCompletedOnboarding
        appTheme = settings.appTheme
        scenarioLanguage = settings.scenarioLanguage
    }

    // MARK: - Style Management

    func setActiveWritingStyle(_ profile: WritingStyleProfile) {
        guard !profile.isArchived else {
            Self.logger.warning("Attempted to activate archived style '\(profile.displayName)'")
            return
        }
        activeWritingStyle = profile
        personaMode = profile.basePersona
        settings.personaMode = profile.basePersona
        settings.activeWritingStyleID = profile.id
    }

    func createOrUpdateWritingStyle(_ profile: WritingStyleProfile) {
        do {
            try styleRepository.saveProfile(profile)
            refreshStyles()
        } catch {
            Self.logger.error("createOrUpdateWritingStyle failed: \(error.localizedDescription)")
            // Preserve current state on failure — no mutation
        }
    }

    func archiveWritingStyle(id: UUID) {
        do {
            try styleRepository.archiveProfile(id: id)
            // If archived style was active, fall back to built-in
            if activeWritingStyle.id == id {
                let fallback = WritingStyleProfile.builtIn(for: activeWritingStyle.basePersona)
                setActiveWritingStyle(fallback)
            }
            refreshStyles()
        } catch {
            Self.logger.error("archiveWritingStyle failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Existing persona API (backward compat)

    func setPersona(_ mode: PersonaMode) {
        personaMode = mode
        settings.personaMode = mode
        // Update active style to the matching built-in if the current style's base persona differs
        if activeWritingStyle.basePersona != mode {
            let matching = writingStyles.first(where: { $0.basePersona == mode && $0.isBuiltIn && !$0.isArchived })
                ?? WritingStyleProfile.builtIn(for: mode)
            activeWritingStyle = matching
            settings.activeWritingStyleID = matching.id
        }
    }

    func setTheme(_ theme: AppTheme) {
        appTheme = theme
        settings.appTheme = theme
    }

    func setScenarioLanguage(_ language: ScenarioLanguage) {
        scenarioLanguage = language
        settings.scenarioLanguage = language
    }

    func completeOnboarding() {
        settings.hasCompletedOnboarding = true
        hasCompletedOnboarding = true
        telemetry.increment(key: "onboarding_completed")
    }

    // MARK: - Private

    private func resolveActiveStyle() -> WritingStyleProfile {
        if let storedID = settings.activeWritingStyleID {
            do {
                if let profile = try styleRepository.fetchProfile(id: storedID), !profile.isArchived {
                    return profile
                }
            } catch {
                Self.logger.error("resolveActiveStyle fetchProfile failed: \(error.localizedDescription)")
            }
        }
        return WritingStyleProfile.builtIn(for: settings.personaMode)
    }

    private func refreshStyles() {
        do {
            writingStyles = try styleRepository.fetchAllProfiles(includeArchived: false)
        } catch {
            Self.logger.error("refreshStyles failed: \(error.localizedDescription)")
        }
    }
}

enum AppTab: String, CaseIterable {
    case home
    case moments
    case discover
    case legacy
    case vault

    var title: String {
        switch self {
        case .home:
            return LC("Home", "홈", "Accueil", "Inicio", "Home", "首页", "होम", "ホーム")
        case .moments:
            return LC("Moments", "기억", "Moments", "Momentos", "Momenti", "片段", "पल", "思い出")
        case .discover:
            return LC("Discover", "탐색", "Découvrir", "Descubrir", "Scopri", "发现", "खोज", "見つける")
        case .legacy:
            return LC("Legacy", "레거시", "Héritage", "Legado", "Eredità", "传承", "विरासत", "レガシー")
        case .vault:
            return LC("Vault", "보관함", "Coffre", "Bóveda", "Archivio", "保险库", "वॉल्ट", "保管庫")
        }
    }

    var icon: String {
        switch self {
        case .home: return "house"
        case .moments: return "clock"
        case .discover: return "magnifyingglass"
        case .legacy: return "book"
        case .vault: return "lock.shield"
        }
    }
}
