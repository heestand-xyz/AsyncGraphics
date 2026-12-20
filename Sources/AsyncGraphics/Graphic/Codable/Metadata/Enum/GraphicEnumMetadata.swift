import Foundation
import CoreGraphics

public struct GraphicEnumMetadata<T: GraphicEnum>: GraphicDocumented, Codable, Sendable where T.RawValue == String {
    
    public var value: T
    public var defaultValue: T
    let documentation: GraphicPropertyDocumentation
    public var docs: String { documentation.text }
    public var docsResource: LocalizedStringResource? { documentation.resource }

    private enum CodingKeys: String, CodingKey {
        case value, defaultValue
        case documentation = "docs"
    }
    
    init(value: T, docs: String = "") {
        self.init(value: value, documentation: .literal(docs))
    }

    init(value: T, documentation: GraphicPropertyDocumentation) {
        self.value = value
        defaultValue = value
        self.documentation = documentation
    }
}
