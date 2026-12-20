import Foundation
import SwiftUI
import CoreGraphics
import PixelColor

extension CodableGraphic.Effect.Color {
    
    @GraphicMacro
    public final class Saliency: ColorEffectGraphicProtocol {
        
        public var docsResource: LocalizedStringResource? {
            .ag("docs.graphic.effect.color.saliency")
        }
        
        public var tagResources: [LocalizedStringResource] {
            [.ag("tag.attention"), .ag("tag.objectness"), .ag("tag.heatMap")]
        }
        
        public var saliencyType: GraphicEnumMetadata<Graphic.SaliencyType> = .init(value: .attention, documentation: .localized("docs.graphic.effect.color.saliency.property.saliencyType"))
        
        public var keepResolution: GraphicMetadata<Bool> = .init(value: .fixed(false), documentation: .localized("docs.graphic.effect.color.saliency.property.keepResolution"))
        
        public func render(
            with graphic: Graphic,
            options: Graphic.EffectOptions = []
        ) async throws -> Graphic {
            if #available(iOS 18.0, tvOS 18.0, macOS 15.0, visionOS 2.0, *) {
                if keepResolution.value.eval(at: graphic.resolution) {
                    try await graphic.saliency(of: saliencyType.value)
                } else {
                    try await graphic.rawSaliency(of: saliencyType.value)
                }
            } else {
                try await .color(.clear, resolution: graphic.resolution)
            }
        }
        
        @VariantMacro
        public enum Variant: String, GraphicVariant {
            case attention
            case objectness
        }

        public func edit(variant: Variant) {
            switch variant {
            case .attention:
                saliencyType = .init(value: .attention)
            case .objectness:
                saliencyType = .init(value: .objectness)
            }
        }
    }
}
