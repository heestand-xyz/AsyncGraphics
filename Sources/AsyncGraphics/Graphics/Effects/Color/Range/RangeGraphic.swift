import Foundation
import SwiftUI
import CoreGraphics
import PixelColor

extension CodableGraphic.Effect.Color {
    
    @GraphicMacro
    public final class Range: ColorEffectGraphicProtocol {
        
        public var docsResource: LocalizedStringResource? {
            .ag("docs.graphic.effect.color.range")
        }
        
        public var referenceLow: GraphicMetadata<CGFloat> = .init(value: .zero)
        public var referenceHigh: GraphicMetadata<CGFloat> = .init(value: .one)
        
        public var targetLow: GraphicMetadata<CGFloat> = .init(value: .zero)
        public var targetHigh: GraphicMetadata<CGFloat> = .init(value: .one)
        
        public var includeAlpha: GraphicMetadata<Bool> = .init(value: .fixed(false))
        
        public func render(
            with graphic: Graphic,
            options: Graphic.EffectOptions = []
        ) async throws -> Graphic {
            
             try await graphic.range(
                referenceLow: referenceLow.value.eval(at: graphic.resolution),
                referenceHigh: referenceHigh.value.eval(at: graphic.resolution),
                targetLow: targetLow.value.eval(at: graphic.resolution),
                targetHigh: targetHigh.value.eval(at: graphic.resolution),
                includeAlpha: includeAlpha.value.eval(at: graphic.resolution),
                options: options)
        }
        
        @VariantMacro
        public enum Variant: String, GraphicVariant {
            case regular
        }

        public func edit(variant: Variant) {}
    }
}
