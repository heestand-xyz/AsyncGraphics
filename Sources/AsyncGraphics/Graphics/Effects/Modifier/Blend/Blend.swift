//
//  Created by Anton Heestand on 2022-04-03.
//

import Metal
import SwiftUI
import CoreGraphicsExtensions

extension Graphic {
    
    private struct BlendUniforms: Uniforms {
        let blendingMode: Int32
        let placement: Int32
        let offset: PointUniform
        let rotation: Float
        let scale: Float
        let size: SizeUniform
        let horizontalAlignment: Int32
        let verticalAlignment: Int32
        let mainResolution: SizeUniform
        let modifierResolution: SizeUniform
    }
    
    @EnumMacro
    public enum Alignment: String, GraphicEnum {
        
        case topLeading
        case top
        case topTrailing
        
        case leading
        case center
        case trailing
        
        case bottomLeading
        case bottom
        case bottomTrailing
        
        var horizontalIndex: Int32 {
            switch self {
            case .leading, .topLeading, .bottomLeading:
                return -1
            case .center, .top, .bottom:
                return 0
            case .trailing, .topTrailing, .bottomTrailing:
                return 1
            }
        }
        
        var verticalIndex: Int32 {
            switch self {
            case .top, .topLeading, .topTrailing:
                return -1
            case .center, .leading, .trailing:
                return 0
            case .bottom, .bottomLeading, .bottomTrailing:
                return 1
            }
        }
    }
    
    public mutating func blend(
        with graphic: Graphic,
        blendingMode: BlendMode,
        placement: Placement = .fit,
        alignment: Alignment = .center,
        options: EffectOptions = []
    ) async throws {
        
        self = try await blended(
            with: graphic,
            blendingMode: blendingMode,
            placement: placement,
            alignment: alignment,
            options: options.union(.replace)
        )
    }
    
    public func blended(
        with graphic: Graphic,
        blendingMode: BlendMode,
        placement: Placement = .fit,
        alignment: Alignment = .center,
        referenceResolutions: (main: CGSize, modifier: CGSize)? = nil,
        options: EffectOptions = []
    ) async throws -> Graphic {
        
        try await Renderer.render(
            name: "Blend",
            shader: .name("blend"),
            graphics: [
                self,
                graphic
            ],
            uniforms: BlendUniforms(
                blendingMode: Int32(blendingMode.rawIndex),
                placement: Int32(placement.index),
                offset: .zero,
                rotation: 0.0,
                scale: 1.0,
                size: .one,
                horizontalAlignment: alignment.horizontalIndex,
                verticalAlignment: alignment.verticalIndex,
                mainResolution: (referenceResolutions?.main ?? resolution).uniform,
                modifierResolution: (referenceResolutions?.modifier ?? graphic.resolution).uniform
            ),
            options: Renderer.Options(
                addressMode: options.addressMode, 
                filter: options.filter,
                targetSourceTexture: options.contains(.replace)
            )
        )
    }
    
    public mutating func frameBlend(
        with graphic: Graphic,
        blendingMode: BlendMode,
        placement: Placement = .fit,
        alignment: Alignment = .center,
        frame: CGRect,
        rotation: Angle = .zero,
        options: EffectOptions = []
    ) async throws {
        self = try await frameBlended(
            with: graphic,
            blendingMode: blendingMode,
            placement: placement,
            alignment: alignment,
            frame: frame,
            rotation: rotation,
            options: options.union(.replace)
        )
    }
    
    @available(*, deprecated, renamed: "transformBlend(with:blendingMode:placement:alignment:offset:rotation:scale:size:options:)", message: "Translation has been renamed to offset with a new calculation for non fixed placements.")
    public mutating func transformBlend(
        with graphic: Graphic,
        blendingMode: BlendMode,
        placement: Placement = .fit,
        alignment: Alignment = .center,
        translation: CGPoint = .zero,
        rotation: Angle = .zero,
        scale: CGFloat = 1.0,
        size: CGSize? = nil,
        options: EffectOptions = []
    ) async throws {
        try await transformBlend(
            with: graphic,
            blendingMode: blendingMode,
            placement: placement,
            alignment: alignment,
            offset: translation,
            rotation: rotation,
            scale: scale,
            size: size,
            options: options
        )
    }
    
    public mutating func transformBlend(
        with graphic: Graphic,
        blendingMode: BlendMode,
        placement: Placement = .fit,
        alignment: Alignment = .center,
        offset: CGPoint = .zero,
        rotation: Angle = .zero,
        scale: CGFloat = 1.0,
        size: CGSize? = nil,
        options: EffectOptions = []
    ) async throws {
        self = try await transformBlended(
            with: graphic,
            blendingMode: blendingMode,
            placement: placement,
            alignment: alignment,
            offset: offset,
            rotation: rotation,
            scale: scale,
            size: size,
            options: options.union(.replace)
        )
    }
    
    public func frameBlended(
        with graphic: Graphic,
        blendingMode: BlendMode,
        placement: Placement = .fit,
        alignment: Alignment = .center,
        frame: CGRect,
        rotation: Angle = .zero,
        options: EffectOptions = []
    ) async throws -> Graphic {
        let size: CGSize = placement.frameBlendSize(for: frame, at: resolution)
        let offset: CGPoint = frame.center - resolution / 2
        return try await transformBlended(
            with: graphic,
            blendingMode: blendingMode,
            placement: placement,
            alignment: alignment,
            offset: offset,
            rotation: rotation,
            scale: 1.0,
            size: size,
            options: options
        )
    }
    
    @available(*, deprecated, renamed: "transformBlended(with:blendingMode:placement:alignment:offset:rotation:scale:size:options:)", message: "Translation has been renamed to offset with a new calculation for non fixed placements.")
    public func transformBlended(
        with graphic: Graphic,
        blendingMode: BlendMode,
        placement: Placement = .fit,
        alignment: Alignment = .center,
        translation: CGPoint = .zero,
        rotation: Angle = .zero,
        scale: CGFloat = 1.0,
        size: CGSize? = nil,
        options: EffectOptions = []
    ) async throws -> Graphic {
        try await transformBlended(
            with: graphic,
            blendingMode: blendingMode,
            placement: placement,
            alignment: alignment,
            offset: translation,
            rotation: rotation,
            scale: scale,
            size: size,
            options: options
        )
    }
    
    public func transformBlended(
        with graphic: Graphic,
        blendingMode: BlendMode,
        placement: Placement = .fit,
        alignment: Alignment = .center,
        offset: CGPoint = .zero,
        rotation: Angle = .zero,
        scale: CGFloat = 1.0,
        size: CGSize? = nil,
        options: EffectOptions = []
    ) async throws -> Graphic {
        
        try await renderBlend(
            with: graphic,
            parameters: BlendParameters(
                blendingMode: blendingMode, placement: placement, alignment: alignment,
                offset: offset, rotation: rotation, scale: scale, size: size ?? resolution
            ),
            mainResolution: resolution, modifierResolution: graphic.resolution, options: options
        )
    }

    func renderBlend(
        with graphic: Graphic,
        parameters: BlendParameters,
        mainResolution: CGSize,
        modifierResolution: CGSize,
        options: EffectOptions
    ) async throws -> Graphic {
        let relativeOffset: CGPoint = parameters.offset / mainResolution.height
        let relativeSize: CGSize = parameters.size / mainResolution

        return try await Renderer.render(
            name: "Blend with Transform",
            shader: .name("blend"),
            graphics: [
                self,
                graphic
            ],
            uniforms: BlendUniforms(
                blendingMode: Int32(parameters.blendingMode.rawIndex),
                placement: Int32(parameters.placement.index),
                offset: relativeOffset.uniform,
                rotation: parameters.rotation.uniform,
                scale: Float(parameters.scale),
                size: relativeSize.uniform,
                horizontalAlignment: parameters.alignment.horizontalIndex,
                verticalAlignment: parameters.alignment.verticalIndex,
                mainResolution: mainResolution.uniform,
                modifierResolution: modifierResolution.uniform
            ),
            options: options.union(parameters.options).spatialRenderOptions
        )
    }
}

extension Graphic {
    
    public static func + (lhs: Graphic, rhs: Graphic) async throws -> Graphic {
        try await lhs.blended(with: rhs, blendingMode: .add)
    }
    
    public static func - (lhs: Graphic, rhs: Graphic) async throws -> Graphic {
        try await lhs.blended(with: rhs, blendingMode: .subtract)
    }
    
    public static func * (lhs: Graphic, rhs: Graphic) async throws -> Graphic {
        try await lhs.blended(with: rhs, blendingMode: .multiply)
    }
    
    public static func / (lhs: Graphic, rhs: Graphic) async throws -> Graphic {
        try await lhs.blended(with: rhs, blendingMode: .divide)
    }
}
