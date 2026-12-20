import Foundation
import SwiftUI
import CoreGraphics
import PixelColor

extension CodableGraphic.Effect.Color {
    
    @GraphicMacro
    public final class ChromaKey: ColorEffectGraphicProtocol {
        
        public var docsResource: LocalizedStringResource? {
            .ag("docs.graphic.effect.color.chromaKey")
        }
        
        public var tagResources: [LocalizedStringResource] {
            [.ag("tag.greenScreen"), .ag("tag.backgroundRemoval")]
        }
        
        public var color: GraphicMetadata<PixelColor> = .init(value: .fixed(.rawGreen),
                                                              documentation: .localized("docs.graphic.effect.color.chromaKey.property.color"))
        
        public var range: GraphicMetadata<CGFloat> = .init(value: .fixed(0.1),
                                                           documentation: .localized("docs.graphic.effect.color.chromaKey.property.range"))
        
        public var softness: GraphicMetadata<CGFloat> = .init(value: .fixed(0.1),
                                                              documentation: .localized("docs.graphic.effect.color.chromaKey.property.softness"))
        
        public var edgeDesaturation: GraphicMetadata<CGFloat> = .init(value: .fixed(0.5),
                                                                      documentation: .localized("docs.graphic.effect.color.chromaKey.property.edgeDesaturation"))
        
        public var alphaCrop: GraphicMetadata<CGFloat> = .init(value: .fixed(0.5),
                                                               documentation: .localized("docs.graphic.effect.color.chromaKey.property.alphaCrop"))
        
        public func parameters(at resolution: CGSize) -> Graphic.ChromaKeyParameters {
            var parameters = Graphic.ChromaKeyParameters()
            parameters.range = range.value.eval(at: resolution)
            parameters.softness = softness.value.eval(at: resolution)
            parameters.edgeDesaturation = edgeDesaturation.value.eval(at: resolution)
            parameters.alphaCrop = alphaCrop.value.eval(at: resolution)
            return parameters
        }
        
        public func render(
            with graphic: Graphic,
            options: Graphic.EffectOptions = []
        ) async throws -> Graphic {
            
             try await graphic.chromaKey(
                color: color.value.eval(at: graphic.resolution),
                parameters: parameters(at: graphic.resolution),
                options: options)
        }
        
        @VariantMacro
        public enum Variant: String, GraphicVariant {
            case greenScreen
            case blueScreen
        }

        public func edit(variant: Variant) {
            switch variant {
            case .greenScreen:
                color.value = .fixed(.rawGreen)
            case .blueScreen:
                color.value = .fixed(.rawBlue)
            }
        }
    }
}
