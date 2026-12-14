import Foundation

enum VentLanguage: String, CaseIterable {
    case en, ru, de, es, fr, ptBR = "pt-BR", ja, ko, zhHans = "zh-Hans"

    static let key = "ventLanguage"

    var name: String {
        switch self {
        case .en: return "English"
        case .ru: return "Русский"
        case .de: return "Deutsch"
        case .es: return "Español"
        case .fr: return "Français"
        case .ptBR: return "Português (Brasil)"
        case .ja: return "日本語"
        case .ko: return "한국어"
        case .zhHans: return "简体中文"
        }
    }

    // AppKit alerts and notifications do not inherit SwiftUI's locale.
    private static let bundles = Dictionary(uniqueKeysWithValues: allCases.compactMap { language -> (VentLanguage, Bundle)? in
        let folder = language == .en ? "Base" : language.rawValue
        guard let url = Bundle.main.url(forResource: folder, withExtension: "lproj"),
              let bundle = Bundle(url: url) else { return nil }
        return (language, bundle)
    })

    static func text(_ key: String) -> String {
        let language = UserDefaults.standard.string(forKey: Self.key).flatMap(Self.init(rawValue:)) ?? .en
        guard let bundle = bundles[language] else { return key }
        return bundle.localizedString(forKey: key, value: key, table: nil)
    }
}
