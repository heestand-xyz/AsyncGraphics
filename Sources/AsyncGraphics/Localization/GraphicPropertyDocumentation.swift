import Foundation

/// Keep the original single-string "docs" payload for saved metadata. Package
/// resources are resolved for display, while client-provided text stays literal.
enum GraphicPropertyDocumentation: Codable, Sendable {
    case literal(String)
    case localized(String.LocalizationValue)

    var resource: LocalizedStringResource? {
        guard case .localized(let key) = self else { return nil }
        return .ag(key)
    }

    var text: String {
        switch self {
        case .literal(let text): text
        case .localized(let key): String(localized: .ag(key))
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self = .literal(try container.decode(String.self))
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .literal(let text):
            try container.encode(text)
        case .localized(let key):
            let english = Locale(identifier: "en")
            try container.encode(String(localized: .ag(key, locale: english)))
        }
    }
}
