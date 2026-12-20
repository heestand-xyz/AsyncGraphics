//
//  LocationFromDepth.swift
//  AsyncGraphics
//
//  Created by Anton Heestand with AI on 2026-02-19.
//

import simd
import Foundation

extension Graphic {

    private struct LocationFromDepthPerspectiveUniforms: Uniforms {
        let inverseViewProjectionMatrix: matrix_float4x4
    }

    private struct LocationFromDepthWithCurvatureUniforms: Uniforms {
        let inverseViewMatrix: matrix_float4x4
        let position: SIMD3<Float>
        let aspectRatio: Float
        let near: Float
        let far: Float
        let fieldOfViewRadians: Float
        let curvature: Float
        let orthographicHeight: Float
        let projectionOffset: Float
        let isOrthographic: UInt32
        let padding: SIMD4<Float> = .zero
    }

    private struct LocationFromDepthOrthographicUniforms: Uniforms {
        let cameraWorldMatrix: matrix_float4x4
        let near: Float
        let far: Float
        let halfWidth: Float
        let halfHeight: Float
    }

    public enum LocationFromDepthError: String, AGLocalizedError {
        case nonInvertibleViewProjectionMatrix
        case invalidOrthographicDepthRange

        public func errorResource(in locale: Locale) -> LocalizedStringResource {
            switch self {
            case .nonInvertibleViewProjectionMatrix: return .ag("error.locationFromDepth.nonInvertibleViewProjectionMatrix", locale: locale)
            case .invalidOrthographicDepthRange: return .ag("error.locationFromDepth.invalidOrthographicDepthRange", locale: locale)
            }
        }
    }

    public func locationFromDepth(
        viewProjectionMatrix: matrix_float4x4,
        options: EffectOptions = []
    ) async throws -> Graphic {

        let determinant: Float = simd_determinant(viewProjectionMatrix)
        guard determinant.isFinite, Swift.abs(determinant) > 0.000_000_1 else {
            throw LocationFromDepthError.nonInvertibleViewProjectionMatrix
        }

        let inverseViewProjectionMatrix: matrix_float4x4 = simd_inverse(viewProjectionMatrix)
        return try await locationFromDepth(
            inverseViewProjectionMatrix: inverseViewProjectionMatrix,
            options: options
        )
    }

    public func locationFromDepth(
        inverseViewProjectionMatrix: matrix_float4x4,
        options: EffectOptions = []
    ) async throws -> Graphic {

        try await Renderer.render(
            name: "Location from Depth Perspective",
            shader: .name("locationFromDepthPerspective"),
            graphics: [self],
            uniforms: LocationFromDepthPerspectiveUniforms(
                inverseViewProjectionMatrix: inverseViewProjectionMatrix
            ),
            metadata: Renderer.Metadata(
                resolution: resolution,
                colorSpace: .linearSRGB,
                bits: ._32
            ),
            options: options.spatialRenderOptions
        )
    }

    public func locationFromDepth(
        cameraWorldMatrix: matrix_float4x4,
        cameraPosition: SIMD3<Float>,
        aspectRatio: Float,
        near: Float,
        far: Float,
        fieldOfViewRadians: Float,
        curvature: Float,
        orthographicHeight: Float = 0.0,
        projectionOffset: Float = 0.0,
        isOrthographic: Bool = false,
        options: EffectOptions = []
    ) async throws -> Graphic {

        try await Renderer.render(
            name: "Location from Depth with Curvature",
            shader: .name("locationFromDepthWithCurvature"),
            graphics: [self],
            uniforms: LocationFromDepthWithCurvatureUniforms(
                inverseViewMatrix: cameraWorldMatrix,
                position: cameraPosition,
                aspectRatio: aspectRatio,
                near: near,
                far: far,
                fieldOfViewRadians: fieldOfViewRadians,
                curvature: curvature,
                orthographicHeight: orthographicHeight,
                projectionOffset: projectionOffset,
                isOrthographic: isOrthographic ? 1 : 0
            ),
            metadata: Renderer.Metadata(
                resolution: resolution,
                colorSpace: .linearSRGB,
                bits: ._32
            ),
            options: options.spatialRenderOptions
        )
    }

    public func locationFromDepthOrthographic(
        cameraWorldMatrix: matrix_float4x4,
        near: Float,
        far: Float,
        halfWidth: Float,
        halfHeight: Float,
        options: EffectOptions = []
    ) async throws -> Graphic {

        let depthRange: Float = far - near
        guard depthRange > 0.0, depthRange.isFinite else {
            throw LocationFromDepthError.invalidOrthographicDepthRange
        }

        return try await Renderer.render(
            name: "Location from Depth Orthographic",
            shader: .name("locationFromDepthOrthographic"),
            graphics: [self],
            uniforms: LocationFromDepthOrthographicUniforms(
                cameraWorldMatrix: cameraWorldMatrix,
                near: near,
                far: far,
                halfWidth: halfWidth,
                halfHeight: halfHeight
            ),
            metadata: Renderer.Metadata(
                resolution: resolution,
                colorSpace: .linearSRGB,
                bits: ._32
            ),
            options: options.spatialRenderOptions
        )
    }
}
