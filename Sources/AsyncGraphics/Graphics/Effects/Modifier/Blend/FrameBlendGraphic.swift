import SwiftUI
import CoreGraphics
import CoreGraphicsExtensions

extension CodableGraphic.Effect.Modifier {
    
    @GraphicMacro
    public final class FrameBlend: ModifierEffectGraphicProtocol, BlendEffectGraphicProtocol {
        
        public var docs: String {
            "Blend two graphics together and place the trailing graphic in a frame."
        }
        
        public var tags: [String] {
            Graphic.BlendMode.allCases.map(\.name)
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
            docs: "Pixels outside the main bounds will use the extend mode when sampled. This will mainly affect pixels on the edges."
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
