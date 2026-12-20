import Foundation
import SwiftUI
import CoreGraphics
import CoreGraphicsExtensions
import PixelColor

extension CodableGraphic.Effect.Modifier {
    
    @GraphicMacro
    public final class LumaTransform: ModifierEffectGraphicProtocol, PlacedModifierEffectGraphicProtocol {
        
        public var docsResource: LocalizedStringResource? {
            .ag("docs.graphic.effect.modifier.lumaTransform")
        }
        
        public var tagResources: [LocalizedStringResource] {
            [.ag("tag.luminance")]
        }
        
        public var translation: GraphicMetadata<CGPoint> = .init(value: .zero,
                                                                 minimum: .resolutionMaximum(fraction: -0.5),
                                                                 maximum: .resolutionMaximum(fraction: 0.5),
                                                                 options: .spatial)
        
        public var rotation: GraphicMetadata<Angle> = .init()
                
        public var scale: GraphicMetadata<CGFloat> = .init(value: .one,
                                                           maximum: .fixed(2.0))
        
        public var scaleSize: GraphicMetadata<CGSize> = .init(value: .one,
                                                              maximum: .fixed(CGSize(width: 2.0,
                                                                                     height: 2.0)))
        
        public var placement: GraphicEnumMetadata<Graphic.Placement> = .init(value: .fill)
        
        public var lumaGamma: GraphicMetadata<CGFloat> = .init(value: .fixed(1.0),
                                                               maximum: .fixed(2.0),
                                                               documentation: .localized("docs.graphic.effect.modifier.lumaTransform.property.lumaGamma"))
        
        public var extendMode: GraphicEnumMetadata<Graphic.ExtendMode> = .init(
            value: .zero,
            documentation: .localized("docs.graphic.effect.modifier.lumaTransform.property.extendMode")
        )
        
        public func requiresFullResolutionSource(at resolution: CGSize) -> Bool {
            translation.value.eval(at: resolution) != .zero ||
                rotation.value.eval(at: resolution) != .zero ||
                scale.value.eval(at: resolution) != 1 ||
                scaleSize.value.eval(at: resolution) != .one
        }

        public func render(
            with graphic: Graphic,
            modifier modifierGraphic: Graphic,
            geometry: Graphic.ModifierGeometry? = nil,
            options: Graphic.EffectOptions = []
        ) async throws -> Graphic {
            let resolution: CGSize = geometry?.mainResolution ?? graphic.resolution
            
            return try await graphic.lumaTransformed(
                with: modifierGraphic,
                translation: translation.value.eval(at: resolution),
                rotation: rotation.value.eval(at: resolution),
                scale: scale.value.eval(at: resolution),
                scaleSize: scaleSize.value.eval(at: resolution),
                lumaGamma: lumaGamma.value.eval(at: resolution),
                placement: placement.value,
                geometry: geometry,
                options: options.union(extendMode.value.options)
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
