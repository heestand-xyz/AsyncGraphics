import Foundation

/// Resolve at presentation time so standalone apps and hosts with a language
/// override can use the same error without changing process-wide preferences.
public protocol AGLocalizedError: LocalizedError, CustomLocalizedStringResourceConvertible {
    func errorResource(in locale: Locale) -> LocalizedStringResource
}

public extension AGLocalizedError {
    var localizedStringResource: LocalizedStringResource {
        errorResource(in: .current)
    }

    var errorDescription: String? {
        description(in: .current)
    }

    func description(in locale: Locale) -> String {
        String(localized: errorResource(in: locale))
    }
}
