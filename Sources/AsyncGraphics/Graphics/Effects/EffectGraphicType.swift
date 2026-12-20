import Foundation

public enum EffectGraphicType: Codable, Equatable {
    
    case color(ColorEffectGraphicType)
    case space(SpaceEffectGraphicType)
    case modifier(ModifierEffectGraphicType)
    case convert(ConvertEffectGraphicType)
}

extension EffectGraphicType: GraphicName {
    
    public var name: String { String(localized: nameResource) }

    public var nameResource: LocalizedStringResource {
        switch self {
        case .color(let color):
            color.nameResource
        case .space(let space):
            space.nameResource
        case .modifier(let modifier):
            modifier.nameResource
        case .convert(let convert):
            convert.nameResource
        }
    }
}

extension EffectGraphicType {
    
    public var symbolName: String {
        switch self {
        case .color(let color):
            color.symbolName
        case .space(let space):
            space.symbolName
        case .modifier(let modifier):
            modifier.symbolName
        case .convert(let convert):
            convert.symbolName
        }
    }
}

extension EffectGraphicType {
    
    public var complexity: GraphicComplexity {
        switch self {
        case .color(let color):
            color.complexity
        case .space(let space):
            space.complexity
        case .modifier(let modifier):
            modifier.complexity
        case .convert(let convert):
            convert.complexity
        }
    }
}

extension EffectGraphicType: CaseIterable {
    
    public static var allCases: [EffectGraphicType] {
        ColorEffectGraphicType.allCases.map { .color($0) }
        + SpaceEffectGraphicType.allCases.map { .space($0) }
        + ModifierEffectGraphicType.allCases.map { .modifier($0) }
        + ConvertEffectGraphicType.allCases.map { .convert($0) }
    }
}

extension EffectGraphicType {
    
    public var type: EffectGraphicProtocol.Type {
        switch self {
        case .color(let color):
            color.type
        case .space(let space):
            space.type
        case .modifier(let modifier):
            modifier.type
        case .convert(let convert):
            convert.type
        }
    }
}
