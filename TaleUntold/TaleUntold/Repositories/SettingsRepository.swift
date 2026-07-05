import CoreData
import Foundation
import os

@MainActor
final class SettingsRepository {
    private let persistence: PersistenceController
    private static let logger = Logger(subsystem: "com.taleuntold.app", category: "SettingsRepository")

    nonisolated init(persistence: PersistenceController = .shared) {
        self.persistence = persistence
    }

    private var viewContext: NSManagedObjectContext {
        persistence.container.viewContext
    }

    // MARK: - Bootstrap default settings

    func bootstrapDefaults() {
        let defaults: [(String, Any)] = [
            ("biometric_lock_enabled", false),
            ("offline_only_mode", true),
            ("app_theme", AppTheme.paper.rawValue),
            ("prompt_refresh_daily_limit", Int64(10)),
            ("schema_version", Int64(1)),
            ("active_embedding_model_id", "embed-small-v1"),
            ("active_embedding_dimension", Int64(384)),
            ("active_embedding_version", Int64(1)),
            ("embedding_reindex_required", false),
            // Default is handled by dynamic detection in getter if not set
        ]

        for (key, value) in defaults {
            if fetchSetting(key: key) == nil {
                switch value {
                case let b as Bool: setBool(key: key, value: b)
                case let i as Int64: setInt(key: key, value: i)
                case let s as String: setString(key: key, value: s)
                default: break
                }
            }
        }
    }

    // MARK: - Getters

    func getBool(key: String) -> Bool? {
        fetchSetting(key: key)?.boolValue?.boolValue
    }

    func getString(key: String) -> String? {
        fetchSetting(key: key)?.stringValue
    }

    func getInt(key: String) -> Int64? {
        fetchSetting(key: key)?.intValue?.int64Value
    }

    // MARK: - Setters

    func setBool(key: String, value: Bool) {
        let setting = findOrCreate(key: key)
        setting.boolValue = NSNumber(value: value)
        setting.updatedAt = Date()
        save()
    }

    func setString(key: String, value: String) {
        let setting = findOrCreate(key: key)
        setting.stringValue = value
        setting.updatedAt = Date()
        save()
    }

    func setInt(key: String, value: Int64) {
        let setting = findOrCreate(key: key)
        setting.intValue = NSNumber(value: value)
        setting.updatedAt = Date()
        save()
    }

    // MARK: - Convenience

    var isBiometricLockEnabled: Bool {
        get { getBool(key: "biometric_lock_enabled") ?? false }
        set { setBool(key: "biometric_lock_enabled", value: newValue) }
    }

    var personaMode: PersonaMode {
        get {
            guard let raw = getString(key: "persona_mode_default") else { return .diaryKeeper }
            return PersonaMode(rawValue: raw) ?? .diaryKeeper
        }
        set { setString(key: "persona_mode_default", value: newValue.rawValue) }
    }

    var appTheme: AppTheme {
        get {
            guard let raw = getString(key: "app_theme") else { return .paper }
            // Migrate legacy raw values from v1.2 and earlier
            switch raw {
            case "night":  return .nightStudio
            case "sepia":  return .warmJournal
            default:       return AppTheme(rawValue: raw) ?? .paper
            }
        }
        set { setString(key: "app_theme", value: newValue.rawValue) }
    }

    var activeEmbeddingModelId: String {
        getString(key: "active_embedding_model_id") ?? "embed-small-v1"
    }

    var activeEmbeddingDimension: Int32 {
        Int32(getInt(key: "active_embedding_dimension") ?? 384)
    }

    var activeEmbeddingVersion: Int16 {
        Int16(getInt(key: "active_embedding_version") ?? 1)
    }

    var isEmbeddingReindexRequired: Bool {
        getBool(key: "embedding_reindex_required") ?? false
    }

    var hasCompletedOnboarding: Bool {
        get { getBool(key: "onboarding_completed") ?? false }
        set { setBool(key: "onboarding_completed", value: newValue) }
    }

    var scenarioLanguage: ScenarioLanguage {
        get {
            if let raw = getString(key: "scenario_language"), let lang = ScenarioLanguage(rawValue: raw) {
                AppLanguageStore.persist(lang)
                return lang
            }
            
            // System language detection (Hybrid approach)
            let preferredLanguage = Locale.preferredLanguages.first ?? "en"
            let languageCode = String(preferredLanguage.prefix(2))
            
            // Map system language to supported ScenarioLanguage
            if let detected = ScenarioLanguage(rawValue: languageCode) {
                AppLanguageStore.persist(detected)
                return detected
            }
            
            AppLanguageStore.persist(.english)
            return .english
        }
        set {
            setString(key: "scenario_language", value: newValue.rawValue)
            AppLanguageStore.persist(newValue)
        }
    }

    var activeWritingStyleID: UUID? {
        get {
            guard let raw = getString(key: "active_writing_style_id"), !raw.isEmpty else { return nil }
            return UUID(uuidString: raw)
        }
        set {
            if let id = newValue {
                setString(key: "active_writing_style_id", value: id.uuidString)
            } else {
                deleteKey("active_writing_style_id")
            }
        }
    }

    // MARK: - Private

    func deleteKey(_ key: String) {
        guard let setting = fetchSetting(key: key) else { return }
        viewContext.delete(setting)
        save()
    }

    private func save() {
        do {
            try viewContext.save()
        } catch {
            Self.logger.error("Settings save failed: \(error.localizedDescription)")
        }
    }

    private func fetchSetting(key: String) -> AppSetting? {
        let request: NSFetchRequest<AppSetting> = AppSetting.fetchRequest()
        request.predicate = NSPredicate(format: "key == %@", key)
        request.fetchLimit = 1
        do {
            return try viewContext.fetch(request).first
        } catch {
            Self.logger.error("fetchSetting(\(key)) failed: \(error.localizedDescription)")
            return nil
        }
    }

    private func findOrCreate(key: String) -> AppSetting {
        if let existing = fetchSetting(key: key) { return existing }
        let setting = AppSetting(context: viewContext)
        setting.key = key
        setting.updatedAt = Date()
        return setting
    }
}
