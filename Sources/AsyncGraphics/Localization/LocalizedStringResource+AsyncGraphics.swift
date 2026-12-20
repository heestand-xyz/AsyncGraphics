import Foundation

extension LocalizedStringResource {
    /// Look up an AsyncGraphics catalog entry in the package's own bundle.
    static func ag(_ key: String.LocalizationValue, locale: Locale = .current) -> Self {
        Self(key, locale: locale, bundle: .atURL(Bundle.module.bundleURL))
    }
}
