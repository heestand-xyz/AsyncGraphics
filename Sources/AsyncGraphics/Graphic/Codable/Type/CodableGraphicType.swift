import Foundation

public enum CodableGraphicType: Codable, Equatable {
    
    case content(ContentGraphicType)
    case effect(EffectGraphicType)
    
}

extension CodableGraphicType: GraphicName {
    
    public var name: String { String(localized: nameResource) }

    public var nameResource: LocalizedStringResource {
        switch self {
        case .content(let content):
            content.nameResource
        case .effect(let effect):
            effect.nameResource
        }
    }
}

extension CodableGraphicType {
    
    public var symbolName: String {
        switch self {
        case .content(let content):
            content.symbolName
        case .effect(let effect):
            effect.symbolName
        }
    }
}

extension CodableGraphicType {
    
    public var complexity: GraphicComplexity {
        switch self {
        case .content(let content):
            content.complexity
        case .effect(let effect):
            effect.complexity
        }
    }
}

extension CodableGraphicType: CaseIterable {
    
    public static var allCases: [CodableGraphicType] {
        ContentGraphicType.allCases.map { .content($0) } +
        EffectGraphicType.allCases.map { .effect($0) }
    }
}

extension CodableGraphicType {
    
    public var type: CodableGraphicProtocol.Type {
        switch self {
        case .content(let content):
            content.type
        case .effect(let effect):
            effect.type
        }
    }
    
    public func instance() -> CodableGraphicProtocol {
        type.init()
    }
}
