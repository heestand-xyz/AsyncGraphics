import Foundation
import SwiftUI
import CoreGraphics

extension CodableGraphic.Effect.Modifier {
    
    @GraphicMacro
    public final class TransformBlend: ModifierEffectGraphicProtocol, BlendEffectGraphicProtocol {
        
        public var docsResource: LocalizedStringResource? {
            .ag("docs.graphic.effect.modifier.transformBlend")
        }
        
        public var tagResources: [LocalizedStringResource] {
            Graphic.BlendMode.allCases.map(\.nameResource)
        }
        
        public var blendingMode: GraphicEnumMetadata<Graphic.BlendMode> = .init(value: .add)
        
        public var placement: GraphicEnumMetadata<Graphic.Placement> = .init(value: .fill)

        public var alignment: GraphicEnumMetadata<Graphic.Alignment> = .init(value: .center)
        
        public var offset: GraphicMetadata<CGPoint> = .init(
            value: .fixed(.zero),
            minimum: .resolutionMaximum(fraction: -0.5),
            maximum: .resolutionMaximum(fraction: 0.5),
            options: .spatial)

        public var rotation: GraphicMetadata<Angle> = .init(
            value: .fixed(.zero))
        
        public var scale: GraphicMetadata<CGFloat> = .init(
            value: .fixed(.one))
        
        public var size: GraphicMetadata<CGSize> = .init(
            value: .resolution,
            minimum: .fixed(.zero),
            maximum: .resolution,
            options: .spatial)
        
        public var extendMode: GraphicEnumMetadata<Graphic.ExtendMode> = .init(
            value: .zero,
            documentation: .localized("docs.graphic.effect.modifier.transformBlend.property.extendMode")
        )
        
        public func blendParameters(at resolution: CGSize) -> Graphic.BlendParameters {
            return Graphic.BlendParameters(
                blendingMode: blendingMode.value, placement: placement.value, alignment: alignment.value,
                offset: offset.value.eval(at: resolution), rotation: rotation.value.eval(at: resolution),
                scale: scale.value.eval(at: resolution), size: size.value.eval(at: resolution),
                options: extendMode.value.options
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
