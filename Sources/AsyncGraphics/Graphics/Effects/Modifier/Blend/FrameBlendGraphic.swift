import Foundation
import SwiftUI
import CoreGraphics
import CoreGraphicsExtensions

extension CodableGraphic.Effect.Modifier {
    
    @GraphicMacro
    public final class FrameBlend: ModifierEffectGraphicProtocol, BlendEffectGraphicProtocol {
        
        public var docsResource: LocalizedStringResource? {
            .ag("docs.graphic.effect.modifier.frameBlend")
        }
        
        public var tagResources: [LocalizedStringResource] {
            Graphic.BlendMode.allCases.map(\.nameResource)
        }
        
        public var blendingMode: GraphicEnumMetadata<Graphic.BlendMode> = .init(value: .add)
        
        public var placement: GraphicEnumMetadata<Graphic.Placement> = .init(value: .fill)

        public var alignment: GraphicEnumMetadata<Graphic.Alignment> = .init(value: .center)

        public var frame: GraphicMetadata<CGRect> = .init(
            value: .resolution,
            maximum: .resolution,
            options: .spatial)

        public var rotation: GraphicMetadata<Angle> = .init(
            value: .fixed(.zero))
        
        public var extendMode: GraphicEnumMetadata<Graphic.ExtendMode> = .init(
            value: .zero,
            documentation: .localized("docs.graphic.effect.modifier.frameBlend.property.extendMode")
        )
        
        public func blendParameters(at resolution: CGSize) -> Graphic.BlendParameters {
            let rect: CGRect = frame.value.eval(at: resolution)
            return Graphic.BlendParameters(
                blendingMode: blendingMode.value, placement: placement.value, alignment: alignment.value,
                offset: rect.center - resolution / 2, rotation: rotation.value.eval(at: resolution),
                size: placement.value.frameBlendSize(for: rect, at: resolution), options: extendMode.value.options
            )
        }

        public func render(
            with graphic: Graphic,
            modifier modifierGraphic: Graphic,
            options: Graphic.EffectOptions = []
        ) async throws -> Graphic {
                       
            try await blendParameters(at: graphic.resolution).render(
                with: graphic, modifier: modifierGraphic, mainResolution: graphic.resolution,
                modifierResolution: modifierGraphic.resolution, options: options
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
