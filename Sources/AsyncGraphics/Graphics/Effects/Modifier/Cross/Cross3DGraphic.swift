import Foundation
import SwiftUI
import Spatial
import CoreGraphics

extension CodableGraphic3D.Effect.Modifier {
    
    @GraphicMacro
    public final class Cross: ModifierEffectGraphic3DProtocol {
        
        public var docsResource: LocalizedStringResource? {
            .ag("docs.graphic.effect.modifier.cross")
        }
        
        public var tagResources: [LocalizedStringResource] {
            [.ag("tag.average")]
        }
        
        public var fraction: GraphicMetadata<CGFloat> = .init(value: .fixed(0.5))
        
        public var placement: GraphicEnumMetadata<Graphic.Placement> = .init(value: .fill)

        public func render(
            with graphic: Graphic3D,
            modifier modifierGraphic: Graphic3D,
            options: Graphic3D.EffectOptions = [.edgeStretch]
        ) async throws -> Graphic3D {
                       
            try await graphic.cross(
                with: modifierGraphic,
                fraction: fraction.value.eval(at: graphic.resolution),
                placement: placement.value,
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
