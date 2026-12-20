import Foundation
import SwiftUI
import Spatial
import CoreGraphics
import PixelColor

extension CodableGraphic3D.Effect.Modifier {
    
    @GraphicMacro
    public final class LumaTransform: ModifierEffectGraphic3DProtocol {
        
        public var docsResource: LocalizedStringResource? {
            .ag("docs.graphic.effect.modifier.lumaTransform")
        }
        
        public var tagResources: [LocalizedStringResource] {
            [.ag("tag.luminance")]
        }
        
        public var translation: GraphicMetadata<Point3D> = .init(value: .zero,
                                                                 minimum: .resolutionMaximum(fraction: -0.5),
                                                                 maximum: .resolutionMaximum(fraction: 0.5),
                                                                 options: .spatial)
        
        public var rotation: GraphicMetadata<Point3D> = .init(value: .zero,
                                                              maximum: .one)
                
        public var scale: GraphicMetadata<CGFloat> = .init(value: .one,
                                                           maximum: .fixed(2.0))
        
        public var scaleSize: GraphicMetadata<Size3D> = .init(value: .one,
                                                              maximum: .fixed(Size3D(width: 2.0,
                                                                                     height: 2.0,
                                                                                     depth: 2.0)))
        
        public var placement: GraphicEnumMetadata<Graphic.Placement> = .init(value: .fill)
        
        public var lumaGamma: GraphicMetadata<CGFloat> = .init(value: .fixed(1.0),
                                                               maximum: .fixed(2.0),
                                                               documentation: .localized("docs.graphic.effect.modifier.lumaTransform.property.lumaGamma"))
        
        public var extendMode: GraphicEnumMetadata<Graphic.ExtendMode> = .init(
            value: .zero,
            documentation: .localized("docs.graphic3D.effect.modifier.lumaTransform.property.extendMode")
        )
        
        public func render(
            with graphic: Graphic3D,
            modifier modifierGraphic: Graphic3D,
            options: Graphic3D.EffectOptions = []
        ) async throws -> Graphic3D {
            
            try await graphic.lumaTransformed(
                with: modifierGraphic,
                translation: translation.value.eval(at: graphic.resolution),
                rotation: rotation.value.eval(at: graphic.resolution),
                scale: scale.value.eval(at: graphic.resolution),
                scaleSize: scaleSize.value.eval(at: graphic.resolution),
                lumaGamma: lumaGamma.value.eval(at: graphic.resolution),
                placement: placement.value,
                options: options.union(extendMode.value.options3D)
            )
        }
        
        @VariantMacro
        public enum Variant: String, GraphicVariant {
            case regular
            case scaledDown
            case scaledUp
        }
        
        public func edit(variant: Variant) {
            switch variant {
            case .regular:
                break
            case .scaledDown:
                scale.value = .fixed(0.5)
            case .scaledUp:
                scale.value = .fixed(2.0)
            }
        }
    }
}
