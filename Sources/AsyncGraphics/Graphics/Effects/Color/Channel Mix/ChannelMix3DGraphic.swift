import Foundation
import CoreGraphics
import Spatial

extension CodableGraphic3D.Effect.Color {
    
    @GraphicMacro
    public final class ChannelMix: ColorEffectGraphic3DProtocol {
        
        public var docsResource: LocalizedStringResource? {
            .ag("docs.graphic.effect.color.channelMix")
        }
        
        public var tagResources: [LocalizedStringResource] {
            [.ag("tag.swizzle")]
        }
        
        public var red: GraphicEnumMetadata<Graphic.ColorChannel> = .init(value: .red,
                                                                          documentation: .localized("docs.graphic.effect.color.channelMix.property.red"))
        
        public var green: GraphicEnumMetadata<Graphic.ColorChannel> = .init(value: .green,
                                                                            documentation: .localized("docs.graphic.effect.color.channelMix.property.green"))
        
        public var blue: GraphicEnumMetadata<Graphic.ColorChannel> = .init(value: .blue,
                                                                           documentation: .localized("docs.graphic.effect.color.channelMix.property.blue"))
        
        public var alpha: GraphicEnumMetadata<Graphic.ColorChannel> = .init(value: .alpha,
                                                                            documentation: .localized("docs.graphic.effect.color.channelMix.property.alpha"))
        
        public func render(
            with graphic: Graphic3D,
            options: Graphic3D.EffectOptions = []
        ) async throws -> Graphic3D {
           
            try await graphic.channelMix(
                red: red.value,
                green: green.value,
                blue: blue.value,
                alpha: alpha.value)
        }
        
        @VariantMacro
        public enum Variant: String, GraphicVariant {
            case redGreen
            case greenBlue
            case blueRed
        }

        public func edit(variant: Variant) {
            switch variant {
            case .redGreen:
                red.value = .green
                green.value = .red
            case .greenBlue:
                green.value = .blue
                blue.value = .green
            case .blueRed:
                blue.value = .red
                red.value = .blue
            }
        }
    }
}
