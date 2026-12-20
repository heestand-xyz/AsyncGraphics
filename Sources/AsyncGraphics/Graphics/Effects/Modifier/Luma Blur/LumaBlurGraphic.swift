import Foundation
import SwiftUI
import CoreGraphics

extension CodableGraphic.Effect.Modifier {
    
    @GraphicMacro
    public final class LumaBlur: ModifierEffectGraphicProtocol, PlacedModifierEffectGraphicProtocol {
        
        public var docsResource: LocalizedStringResource? {
            .ag("docs.graphic.effect.modifier.lumaBlur")
        }
        
        public var tagResources: [LocalizedStringResource] {
            [.ag("tag.luminance")]
        }
        
        public var style: GraphicEnumMetadata<Graphic.LumaBlurType> = .init(value: .layered)
        
        public var radius: GraphicMetadata<CGFloat> = .init(value: .resolutionMinimum(fraction: 0.1),
                                                            maximum: .resolutionMinimum(fraction: 0.5),
                                                            options: .spatial)
        
        public var position: GraphicMetadata<CGPoint> = .init(options: .spatial)
        
        public var rotation: GraphicMetadata<Angle> = .init()
        
        public var lumaGamma: GraphicMetadata<CGFloat> = .init(value: .fixed(1.0),
                                                               maximum: .fixed(2.0),
                                                               documentation: .localized("docs.graphic.effect.modifier.lumaBlur.property.lumaGamma"))
        
        public var sampleCount: GraphicMetadata<Int> = .init(value: .fixed(100),
                                                             minimum: .fixed(1),
                                                             maximum: .fixed(100))
        
        public var layerCount: GraphicMetadata<Int> = .init(value: .fixed(10),
                                                            minimum: .fixed(1),
                                                            maximum: .fixed(10))
        
        public var placement: GraphicEnumMetadata<Graphic.Placement> = .init(value: .fill)
        
        public var extendMode: GraphicEnumMetadata<Graphic.ExtendMode> = .init(
            value: .stretch,
            documentation: .localized("docs.graphic.effect.modifier.lumaBlur.property.extendMode")
        )
        
        public func render(
            with graphic: Graphic,
            modifier modifierGraphic: Graphic,
            geometry: Graphic.ModifierGeometry? = nil,
            options: Graphic.EffectOptions = []
        ) async throws -> Graphic {
            let resolution: CGSize = geometry?.mainResolution ?? graphic.resolution
           
            if style.value == .layered {
    
                return try await graphic.lumaBlurredLayered(
                    with: modifierGraphic,
                    radius: radius.value.eval(at: resolution),
                    lumaGamma: lumaGamma.value.eval(at: resolution),
                    layerCount: layerCount.value.eval(at: resolution),
                    placement: placement.value,
                    geometry: geometry,
                    options: options.union(extendMode.value.options))
                
            } else {
                
                return try await graphic.lumaBlurred(
                    with: modifierGraphic,
                    type: style.value,
                    radius: radius.value.eval(at: resolution),
                    position: position.value.eval(at: resolution),
                    angle: rotation.value.eval(at: resolution),
                    lumaGamma: lumaGamma.value.eval(at: resolution),
                    sampleCount: sampleCount.value.eval(at: resolution),
                    placement: placement.value,
                    geometry: geometry,
                    options: options.union(extendMode.value.options))
            }
        }
        
        public func isVisible(property: Property, at resolution: CGSize) -> Bool {
            switch property {
            case .style:
                true
            case .radius:
                true
            case .position:
                style.value == .zoom
            case .rotation:
                style.value == .angle
            case .sampleCount:
                style.value != .random
            case .lumaGamma:
                true
            case .placement:
                true
            case .layerCount:
                style.value == .layered
            case .extendMode:
                true
            }
        }
        
        @VariantMacro
        public enum Variant: String, GraphicVariant {
            case light
            case medium
            case heavy
            case angle
            case zoom
            case random
        }

        public func edit(variant: Variant) {
            switch variant {
            case .light, .medium, .heavy:
                style.value = .box
            case .angle:
                style.value = .angle
            case .zoom:
                style.value = .zoom
            case .random:
                style.value = .random
            }
            switch variant {
            case .light:
                radius.value = .resolutionMinimum(fraction: 1.0 / 32)
            case .medium:
                radius.value = .resolutionMinimum(fraction: 1.0 / 16)
            case .heavy:
                radius.value = .resolutionMinimum(fraction: 1.0 / 8)
            case .angle:
                radius.value = .resolutionMinimum(fraction: 1.0 / 16)
            case .zoom:
                radius.value = .resolutionMinimum(fraction: 1.0 / 8)
            case .random:
                break
            }
        }
    }
}
