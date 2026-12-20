import Foundation
import SwiftUI
import CoreGraphics

extension CodableGraphic.Effect.Modifier {
    
    @GraphicMacro
    public final class Cross: ModifierEffectGraphicProtocol, PlacedModifierEffectGraphicProtocol {
        
        public var docsResource: LocalizedStringResource? {
            .ag("docs.graphic.effect.modifier.cross")
        }
        
        public var tagResources: [LocalizedStringResource] {
            [.ag("tag.average")]
        }
        
        public var fraction: GraphicMetadata<CGFloat> = .init(value: .fixed(0.5))
        
        public var placement: GraphicEnumMetadata<Graphic.Placement> = .init(value: .fill)

        public func render(
            with graphic: Graphic,
            modifier modifierGraphic: Graphic,
            geometry: Graphic.ModifierGeometry? = nil,
            options: Graphic.EffectOptions = [.edgeStretch]
        ) async throws -> Graphic {
            let resolution: CGSize = geometry?.mainResolution ?? graphic.resolution
                       
            return try await graphic.cross(
                with: modifierGraphic,
                fraction: fraction.value.eval(at: resolution),
                placement: placement.value,
                geometry: geometry,
                options: options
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
