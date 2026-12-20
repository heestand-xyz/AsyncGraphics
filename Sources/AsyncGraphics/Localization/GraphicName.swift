import Foundation

/// A catalog-backed label with a Japanese reading in the same bundle.
public protocol GraphicName {
    var nameResource: LocalizedStringResource { get }
}

public extension GraphicName {
    var kanaNameResource: LocalizedStringResource {
        nameResource.kanaNameResource
    }
}

// MARK: - Japanese Reading

public extension LocalizedStringResource {
    var kanaNameResource: LocalizedStringResource {
        let kanaKey = String.LocalizationValue(stringLiteral: key + ".kana")
        return Self(kanaKey, table: table, locale: Locale(identifier: "ja"), bundle: bundle)
    }
}
