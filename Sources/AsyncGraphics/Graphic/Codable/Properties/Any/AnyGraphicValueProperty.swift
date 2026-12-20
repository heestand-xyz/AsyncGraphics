import Foundation
import SwiftUI

public class AnyGraphicValueProperty: AnyGraphicProperty {
    
    public let type: GraphicValueType
    
    public let key: String
    public let name: String
    private let documentation: GraphicPropertyDocumentation
    public var docs: String { documentation.text }
    public var docsResource: LocalizedStringResource? { documentation.resource }
    
    public let value: String
    public let defaultValue: String
    public let minimumValue: String
    public let maximumValue: String
    
    public let options: GraphicMetadataOptions
    
    private var updateValue: (String) throws -> ()
    
    init<T: GraphicValue>(type: GraphicValueType,
                          key: String,
                          name: String,
                          documentation: GraphicPropertyDocumentation,
                          value: GraphicMetadataValue<T>,
                          defaultValue: GraphicMetadataValue<T>,
                          minimumValue: GraphicMetadataValue<T>,
                          maximumValue: GraphicMetadataValue<T>,
                          options: GraphicMetadataOptions,
                          update: @escaping (GraphicMetadataValue<T>) -> ()) throws {
        
        self.type = type
        
        self.key = key
        self.name = name
        self.documentation = documentation
        
        self.value = try Self.encode(value)
        self.defaultValue = try Self.encode(defaultValue)
        self.minimumValue = try Self.encode(minimumValue)
        self.maximumValue = try Self.encode(maximumValue)
        
        self.options = options
        
        updateValue = { string in
            try update(Self.decode(string))
        }
    }
}

public extension AnyGraphicValueProperty {
    
    func getValue<T: GraphicValue>() throws -> GraphicMetadataValue<T> {
        try Self.decode(value)
    }
    
    func getDefaultValue<T: GraphicValue>() throws -> GraphicMetadataValue<T> {
        try Self.decode(defaultValue)
    }
    
    func getMinimumValue<T: GraphicValue>() throws -> GraphicMetadataValue<T> {
        try Self.decode(minimumValue)
    }
    
    func getMaximumValue<T: GraphicValue>() throws -> GraphicMetadataValue<T> {
        try Self.decode(maximumValue)
    }
    
    func setValue<T: GraphicValue>(_ value: GraphicMetadataValue<T>) throws {
        let encodedValue: String = try Self.encode(value)
        try updateValue(encodedValue)
    }
    
    func setEncodedValue(_ encodedValue: String) throws {
        try updateValue(encodedValue)
    }
}

extension AnyGraphicValueProperty {
    
    static func encode<T: GraphicValue>(_ value: GraphicMetadataValue<T>) throws -> String {
        let encoder = JSONEncoder()
        let data = try encoder.encode(value)
        return String(decoding: data, as: UTF8.self)
    }
    
    static func decode<T: GraphicValue>(_ string: String) throws -> GraphicMetadataValue<T> {
        let decoder = JSONDecoder()
        let data: Data = string.data(using: .utf8)!
        return try decoder.decode(GraphicMetadataValue<T>.self, from: data)
    }
}
