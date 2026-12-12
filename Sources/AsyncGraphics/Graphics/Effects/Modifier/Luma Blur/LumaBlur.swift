//
//  Created by Anton Heestand on 2022-09-10.
//

import SwiftUI
import CoreGraphics
import CoreGraphicsExtensions

extension Graphic {
    
    private struct LumaBlurUniforms: Uniforms {
        let type: UInt32
        let modifierUVScale: SizeUniform
        let aspectRatio: Float
        let count: UInt32
        let radius: Float
        let position: PointUniform
        let angle: Float
        let lumaGamma: Float
        let pureAlpha: UInt32
    }
   
    @EnumMacro
    public enum LumaBlurType: String, GraphicEnum {
        case box
        case angle
        case zoom
        case random
        case layered
    }
    
    public func lumaBlurredLayered(
        with graphic: Graphic,
        radius: CGFloat,
        lumaGamma: CGFloat = 1.0,
        layerCount: Int = 10,
        placement: Placement = .fit,
        geometry: ModifierGeometry? = nil,
        options: EffectOptions = [.edgeStretch]
    ) async throws -> Graphic {
        if layerCount < 1 { return self }
        var blurredGraphic: Graphic = self
        var radius: CGFloat = radius
        for layerIndex in 0..<layerCount {
            // Preserve associated color between passes and normalize only the final output.
            let passOptions = layerIndex == layerCount - 1 ? options : options.subtracting(.pureAlpha)
            blurredGraphic = try await blurredGraphic.lumaBlurredLayeredSinglePass(
                with: graphic,
                radius: radius,
                lumaGamma: lumaGamma,
                placement: placement,
                geometry: geometry,
                options: passOptions
            )
            radius /= 2.0
        }
        return blurredGraphic
    }
    
    public func lumaBlurredLayeredSinglePass(
        with graphic: Graphic,
        radius: CGFloat,
        lumaGamma: CGFloat = 1.0,
        placement: Placement = .fit,
        geometry: ModifierGeometry? = nil,
        options: EffectOptions = [.edgeStretch]
    ) async throws -> Graphic {
        
        try await lumaBlurred(
            with: graphic,
            type: .layered,
            radius: radius,
            lumaGamma: lumaGamma,
            sampleCount: 1,
            placement: placement,
            geometry: geometry,
            options: options
        )
    }
    
    public func lumaBlurredBox(
        with graphic: Graphic,
        radius: CGFloat,
        lumaGamma: CGFloat = 1.0,
        sampleCount: Int = 100,
        placement: Placement = .fit,
        options: EffectOptions = [.edgeStretch]
    ) async throws -> Graphic {
        
        try await lumaBlurred(
            with: graphic,
            type: .box,
            radius: radius,
            lumaGamma: lumaGamma,
            sampleCount: sampleCount,
            placement: placement,
            options: options
        )
    }
 
    public func lumaBlurredZoom(
        with graphic: Graphic,
        radius: CGFloat,
        position: CGPoint? = nil,
        lumaGamma: CGFloat = 1.0,
        sampleCount: Int = 100,
        placement: Placement = .fit,
        options: EffectOptions = [.edgeStretch]
    ) async throws -> Graphic {
        
        try await lumaBlurred(
            with: graphic,
            type: .zoom,
            radius: radius,
            position: position,
            lumaGamma: lumaGamma,
            sampleCount: sampleCount,
            placement: placement,
            options: options
        )
    }
    
    public func lumaBlurredAngle(
        with graphic: Graphic,
        radius: CGFloat,
        angle: Angle,
        lumaGamma: CGFloat = 1.0,
        sampleCount: Int = 100,
        placement: Placement = .fit,
        options: EffectOptions = [.edgeStretch]
    ) async throws -> Graphic {
        
        try await lumaBlurred(
            with: graphic,
            type: .angle,
            radius: radius,
            angle: angle,
            lumaGamma: lumaGamma,
            sampleCount: sampleCount,
            placement: placement,
            options: options
        )
    }
    
    public func lumaBlurredRandom(
        with graphic: Graphic,
        radius: CGFloat,
        lumaGamma: CGFloat = 1.0,
        placement: Placement = .fit,
        options: EffectOptions = [.edgeStretch]
    ) async throws -> Graphic {
        
        try await lumaBlurred(
            with: graphic,
            type: .random,
            radius: radius,
            options: options
        )
    }
    
    func lumaBlurred(
        with graphic: Graphic,
        type: LumaBlurType,
        radius: CGFloat,
        position: CGPoint? = nil,
        angle: Angle = .zero,
        lumaGamma: CGFloat = 1.0,
        sampleCount: Int = 100,
        placement: Placement = .fit,
        geometry: ModifierGeometry? = nil,
        options: EffectOptions = [.edgeStretch]
    ) async throws -> Graphic {
            
        let canvas: CGSize = geometry?.mainResolution ?? resolution
        let relativeRadius: CGFloat = radius / canvas.height
       
        let position: CGPoint = position ?? canvas.asPoint / 2
        let relativePosition: CGPoint = (position - canvas / 2) / canvas.height
        
        return try await Renderer.render(
            name: "Luma Blur",
            shader: .name("lumaBlur"),
            graphics: [
                self,
                graphic
            ],
            uniforms: LumaBlurUniforms(
                type: type.index,
                modifierUVScale: placement.modifierUVScale(main: self, modifier: graphic, geometry: geometry),
                aspectRatio: Float(canvas.width / canvas.height),
                count: UInt32(sampleCount),
                radius: Float(relativeRadius),
                position: relativePosition.uniform,
                angle: angle.uniform,
                lumaGamma: Float(lumaGamma),
                pureAlpha: options.contains(.pureAlpha) ? 1 : 0
            ),
            metadata: geometry?.metadata(for: self),
            options: options.spatialRenderOptions
        )
    }
}
