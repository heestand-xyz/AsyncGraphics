import Foundation

public protocol AnyGraphicProperty: GraphicDocumented, GraphicName {
    var key: String { get }
    var name: String { get }
}

public extension AnyGraphicProperty {
    var nameResource: LocalizedStringResource {
        .graphicPropertyName(for: key)
    }
}

// MARK: - Property Catalog

public extension LocalizedStringResource {
    static func graphicPropertyName(for key: String) -> Self {
        .ag(String.LocalizationValue(stringLiteral: "property." + key))
    }
}
