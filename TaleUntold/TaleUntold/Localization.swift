import Foundation

enum AppLanguageStore {
    private static let runtimeKey = "scenario_language_runtime"

    static func persist(_ language: ScenarioLanguage) {
        UserDefaults.standard.set(language.rawValue, forKey: runtimeKey)
    }

    static var current: ScenarioLanguage {
        if let raw = UserDefaults.standard.string(forKey: runtimeKey),
           let stored = ScenarioLanguage(rawValue: raw) {
            return stored
        }

        let preferredLanguage = Locale.preferredLanguages.first ?? "en"
        let languageCode = String(preferredLanguage.prefix(2))
        return ScenarioLanguage(rawValue: languageCode) ?? .english
    }
}

func L(
    _ language: ScenarioLanguage,
    _ english: String,
    _ korean: String,
    _ french: String,
    _ spanish: String,
    _ italian: String,
    _ chinese: String,
    _ hindi: String,
    _ japanese: String
) -> String {
    switch language {
    case .english: return english
    case .korean: return korean
    case .french: return french
    case .spanish: return spanish
    case .italian: return italian
    case .chinese: return chinese
    case .hindi: return hindi
    case .japanese: return japanese
    }
}

func LC(
    _ english: String,
    _ korean: String,
    _ french: String,
    _ spanish: String,
    _ italian: String,
    _ chinese: String,
    _ hindi: String,
    _ japanese: String
) -> String {
    L(
        AppLanguageStore.current,
        english,
        korean,
        french,
        spanish,
        italian,
        chinese,
        hindi,
        japanese
    )
}
