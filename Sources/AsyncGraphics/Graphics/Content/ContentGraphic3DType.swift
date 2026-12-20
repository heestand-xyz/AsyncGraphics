import Foundation

public enum ContentGraphic3DType: Codable, Equatable {
    
    case shape(ShapeContentGraphic3DType)
    case solid(SolidContentGraphic3DType)
}

extension ContentGraphic3DType: GraphicName {
    
    public var name: String { String(localized: nameResource) }

    public var nameResource: LocalizedStringResource {
        switch self {
        case .shape(let shape):
            shape.nameResource
        case .solid(let solid):
            solid.nameResource
        }
    }
}

extension ContentGraphic3DType {
    
    public var symbolName: String {
        switch self {
        case .shape(let shape):
            shape.symbolName
        case .solid(let solid):
            solid.symbolName
        }
    }
}

extension ContentGraphic3DType {
    
    public var complexity: GraphicComplexity {
        switch self {
        case .shape(let shape):
            shape.complexity
        case .solid(let solid):
            solid.complexity
        }
    }
}

extension ContentGraphic3DType: CaseIterable {
    
    public static var allCases: [ContentGraphic3DType] {
        ShapeContentGraphic3DType.allCases.map { .shape($0) } +
        SolidContentGraphic3DType.allCases.map { .solid($0) }
    }
}

extension ContentGraphic3DType {
    
    public var type: ContentGraphic3DProtocol.Type {
        switch self {
        case .shape(let shape):
            shape.type
        case .solid(let solid):
            solid.type
        }
    }
}
