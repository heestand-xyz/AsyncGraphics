import Foundation
import SwiftUI
import Spatial
import CoreGraphics
import PixelColor

extension CodableGraphic3D.Effect.Modifier {
    
    @GraphicMacro
    public final class LumaLevels: ModifierEffectGraphic3DProtocol {
        
        public var docsResource: LocalizedStringResource? {
            .ag("docs.graphic.effect.modifier.lumaLevels")
        }
        
        public var tagResources: [LocalizedStringResource] {
            [.ag("tag.luminance")]
        }
        
        public var brightness: GraphicMetadata<CGFloat> = .init(value: .fixed(1.0),
                                                                maximum: .fixed(2.0))
        
        public var darkness: GraphicMetadata<CGFloat> = .init()
        
        public var contrast: GraphicMetadata<CGFloat> = .init()
        
        public var gamma: GraphicMetadata<CGFloat> = .init(value: .fixed(1.0),
                                                           documentation: .localized("docs.graphic.effect.modifier.lumaLevels.property.gamma"))
        
        public var isInverted: GraphicMetadata<Bool> = .init()
        
        public var isSmooth: GraphicMetadata<Bool> = .init(documentation: .localized("docs.graphic.effect.modifier.lumaLevels.property.isSmooth"))
        
        public var opacity: GraphicMetadata<CGFloat> = .init(value: .fixed(1.0))
        
        public var offset: GraphicMetadata<CGFloat> = .init(minimum: .fixed(-1.0),
                                                            documentation: .localized("docs.graphic.effect.modifier.lumaLevels.property.offset"))
        
        public var lumaGamma: GraphicMetadata<CGFloat> = .init(value: .fixed(1.0),
                                                               maximum: .fixed(2.0),
                                                               documentation: .localized("docs.graphic.effect.modifier.lumaLevels.property.lumaGamma"))
        
        public var placement: GraphicEnumMetadata<Graphic.Placement> = .init(value: .fill)

        public func render(
            with graphic: Graphic3D,
            modifier modifierGraphic: Graphic3D,
            options: Graphic3D.EffectOptions = [.edgeStretch]
        ) async throws -> Graphic3D {
           
            try await graphic.lumaLevels(
                with: modifierGraphic,
                brightness: brightness.value.eval(at: graphic.resolution),
                darkness: darkness.value.eval(at: graphic.resolution),
                contrast: contrast.value.eval(at: graphic.resolution),
                gamma: gamma.value.eval(at: graphic.resolution),
                invert: isInverted.value.eval(at: graphic.resolution),
                smooth: isSmooth.value.eval(at: graphic.resolution),
                opacity: opacity.value.eval(at: graphic.resolution),
                offset: offset.value.eval(at: graphic.resolution),
                lumaGamma: lumaGamma.value.eval(at: graphic.resolution),
                placement: placement.value,
                options: options
            )
        }
        
        @VariantMacro
        public enum Variant: String, GraphicVariant {
            case bright
            case dim
            case dark
            case contrast
            case smooth
            case gammaHalf
            case gammaDouble
            case semiTransparent
            case inverted
        }
        
        public func edit(variant: Variant) {
            switch variant {
            case .bright:
                brightness.value = .fixed(2.0)
            case .dim:
                brightness.value = .fixed(0.5)
            case .dark:
                darkness.value = .fixed(0.5)
            case .contrast:
                contrast.value = .fixed(0.5)
            case .smooth:
                isSmooth.value = .fixed(true)
            case .gammaHalf:
                gamma.value = .fixed(0.5)
            case .gammaDouble:
                gamma.value = .fixed(2.0)
            case .semiTransparent:
                opacity.value = .fixed(0.5)
            case .inverted:
                isInverted.value = .fixed(true)
            }
        }
    }
}
