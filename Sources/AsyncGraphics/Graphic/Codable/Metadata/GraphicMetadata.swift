import Foundation
import CoreGraphics

public struct GraphicMetadata<T: GraphicValue>: GraphicDocumented, Codable {
    
    public var value: GraphicMetadataValue<T>
    public var defaultValue: GraphicMetadataValue<T>
    
    public let minimumValue: GraphicMetadataValue<T>
    public let maximumValue: GraphicMetadataValue<T>
    
    public let options: GraphicMetadataOptions
    
    let documentation: GraphicPropertyDocumentation
    public var docs: String { documentation.text }
    public var docsResource: LocalizedStringResource? { documentation.resource }

    private enum CodingKeys: String, CodingKey {
        case value, defaultValue, minimumValue, maximumValue, options
        case documentation = "docs"
    }
    
    public init(value: GraphicMetadataValue<T> = T.default,
                minimum: GraphicMetadataValue<T> = T.minimum,
                maximum: GraphicMetadataValue<T> = T.maximum,
                options: GraphicMetadataOptions = [],
                docs: String = "") {
        self.init(value: value, minimum: minimum, maximum: maximum, options: options, documentation: .literal(docs))
    }

    init(value: GraphicMetadataValue<T> = T.default,
         minimum: GraphicMetadataValue<T> = T.minimum,
         maximum: GraphicMetadataValue<T> = T.maximum,
         options: GraphicMetadataOptions = [],
         documentation: GraphicPropertyDocumentation) {
        self.value = value
        defaultValue = value
        minimumValue = minimum
        maximumValue = maximum
        self.options = options
        self.documentation = documentation
    }
}
