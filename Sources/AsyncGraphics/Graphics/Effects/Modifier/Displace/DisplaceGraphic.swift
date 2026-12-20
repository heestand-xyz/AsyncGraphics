import Foundation
import SwiftUI
import CoreGraphics
import PixelColor

extension CodableGraphic.Effect.Modifier {
    
    @GraphicMacro
    public final class Displace: ModifierEffectGraphicProtocol, PlacedModifierEffectGraphicProtocol {
        
        public var docsResource: LocalizedStringResource? {
            .ag("docs.graphic.effect.modifier.displace")
        }
        
        public var offset: GraphicMetadata<CGFloat> = .init(value: .resolutionMinimum(fraction: 0.1),
                                                            options: .spatial)
        
        public var origin: GraphicMetadata<PixelColor> = .init(value: .fixed(.rawGray))
        
        public var placement: GraphicEnumMetadata<Graphic.Placement> = .init(value: .fill)
        
        public var extendMode: GraphicEnumMetadata<Graphic.ExtendMode> = .init(
            value: .stretch,
            documentation: .localized("docs.graphic.effect.modifier.displace.property.extendMode")
        )
        
        public func requiresFullResolutionSource(at resolution: CGSize) -> Bool {
            offset.value.eval(at: resolution) != 0
        }

        public func render(
            with graphic: Graphic,
            modifier modifierGraphic: Graphic,
            geometry: Graphic.ModifierGeometry? = nil,
            options: Graphic.EffectOptions = []
        ) async throws -> Graphic {
            let resolution: CGSize = geometry?.mainResolution ?? graphic.resolution
           
            return try await graphic.displaced(
                with: modifierGraphic,
                offset: offset.value.eval(at: resolution),
                origin: origin.value.eval(at: resolution),
                placement: placement.value,
                geometry: geometry,
                options: options.union(extendMode.value.options)
            )
        }
        
        @VariantMacro
        public enum Variant: String, GraphicVariant {
            case regular
        }

        public func edit(variant: Variant) {
            switch variant {
            case .regular:
                break
            }
        }
    }
}
