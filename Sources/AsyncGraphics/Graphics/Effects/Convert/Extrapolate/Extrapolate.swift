//
//  Extrapolate.swift
//  AsyncGraphics
//
//  Created by Anton Heestand with AI on 2026-12-14.
//

import Foundation
import CoreGraphicsExtensions

extension Graphic {

    public enum ExtrapolateError: AGLocalizedError {
        case invalidCorners
        case invalidResolution
        case invalidSubdivisions

        public func errorResource(in locale: Locale) -> LocalizedStringResource {
            switch self {
            case .invalidCorners: return .ag("error.extrapolate.invalidCorners", locale: locale)
            case .invalidResolution: return .ag("error.extrapolate.invalidResolution", locale: locale)
            case .invalidSubdivisions: return .ag("error.extrapolate.invalidSubdivisions", locale: locale)
            }
        }
    }

    /// Maps a quadrilateral in the input graphic to a rectangular output.
    ///
    /// Specify the corners in input pixels, measured from the top left. To undo
    /// a corner pin, use the same corners, perspective setting and subdivisions.
    public func extrapolated(
        topLeft: CGPoint? = nil,
        topRight: CGPoint? = nil,
        bottomLeft: CGPoint? = nil,
        bottomRight: CGPoint? = nil,
        perspective: Bool = true,
        subdivisions: Int = 32,
        resolution: CGSize? = nil,
        options: EffectOptions = []
    ) async throws -> Graphic {
        let input: CGSize = self.resolution
        let output: CGSize = resolution ?? input
        guard output.width.isFinite, output.height.isFinite, output.width >= 1, output.height >= 1 else {
            throw ExtrapolateError.invalidResolution
        }
        guard subdivisions > 0 else {
            throw ExtrapolateError.invalidSubdivisions
        }

        let topLeft: CGPoint = (topLeft ?? .zero) / input
        let topRight: CGPoint = (topRight ?? CGPoint(x: input.width, y: 0)) / input
        let bottomLeft: CGPoint = (bottomLeft ?? CGPoint(x: 0, y: input.height)) / input
        let bottomRight: CGPoint = (bottomRight ?? input.asPoint) / input
        if output == input,
           topLeft == .zero, topRight == CGPoint(x: 1, y: 0),
           bottomLeft == CGPoint(x: 0, y: 1), bottomRight == CGPoint(x: 1, y: 1) {
            return self
        }

        // A folded or collapsed quad has no one-to-one inverse. Allow either winding.
        let edges: [CGPoint] = [
            topRight - topLeft, bottomRight - topRight,
            bottomLeft - bottomRight, topLeft - bottomLeft
        ]
        let turns: [CGFloat] = edges.indices.map { index in
            let a: CGPoint = edges[index]
            let b: CGPoint = edges[(index + 1) % edges.count]
            return a.x * b.y - a.y * b.x
        }
        guard turns.allSatisfy(\.isFinite),
              turns.allSatisfy({ $0 > 0 }) || turns.allSatisfy({ $0 < 0 }) else {
            throw ExtrapolateError.invalidCorners
        }

        let geometry: WarpMeshCache.Geometry = .cornerPin(
            topLeft: Self.uvFlipY(topLeft),
            topRight: Self.uvFlipY(topRight),
            bottomLeft: Self.uvFlipY(bottomLeft),
            bottomRight: Self.uvFlipY(bottomRight),
            perspective: perspective,
            subdivisions: subdivisions,
            inverse: true
        )
        let vertexBuffer: Renderer.VertexBuffer = try await WarpMeshCache.shared.vertexBuffer(for: geometry)
        return try await Renderer.render(
            name: "Extrapolate",
            shader: .passthrough,
            graphics: [self],
            vertices: .buffer(vertexBuffer, type: .triangle),
            metadata: Renderer.Metadata(resolution: output, colorSpace: colorSpace, bits: bits),
            options: options.spatialRenderOptions
        )
    }
}
