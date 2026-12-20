import Foundation

/// A graphic or property with optional help text. Custom types may still supply plain text.
public protocol GraphicDocumented {
    var docs: String { get }
    var docsResource: LocalizedStringResource? { get }
}

public extension GraphicDocumented {
    var docsResource: LocalizedStringResource? { nil }

    func docs(in locale: Locale) -> String {
        guard var resource = docsResource else { return docs }
        resource.locale = locale
        return String(localized: resource)
    }
}

/// Shared by the 2D and 3D graphic protocols.
public protocol GraphicDocumentation: GraphicDocumented {
    var tags: [String] { get }
    var tagResources: [LocalizedStringResource] { get }
}

public extension GraphicDocumentation {
    var docs: String {
        guard let docsResource else { return "" }
        return String(localized: docsResource)
    }

    var tagResources: [LocalizedStringResource] { [] }

    var tags: [String] {
        tagResources.map { String(localized: $0) }
    }

    func tags(in locale: Locale) -> [String] {
        let resources: [LocalizedStringResource] = tagResources
        guard !resources.isEmpty else { return tags }
        return resources.map { resource in
            var localized: LocalizedStringResource = resource
            localized.locale = locale
            return String(localized: localized)
        }
    }

    /// Collect once when indexing. Preserve the order of English tags and Japanese aliases.
    var searchTags: [String] {
        var seen: Set<String> = []
        let english: [String] = tags(in: Locale(identifier: "en"))
        let japanese: [String] = tags(in: Locale(identifier: "ja"))
        return (english + japanese).filter { seen.insert($0).inserted }
    }
}
