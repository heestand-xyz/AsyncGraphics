import CoreGraphicsExtensions
import SwiftUI

public protocol BlendEffectGraphicProtocol: ModifierEffectGraphicProtocol {
    func blendParameters(at resolution: CGSize) -> Graphic.BlendParameters
}

extension Graphic {

    /// Blend geometry in the pixel coordinates of the full-size main graphic.
    public struct BlendParameters {
        let blendingMode: BlendMode
        let placement: Placement
        let alignment: Alignment
        var offset: CGPoint = .zero
        var rotation: Angle = .zero
        var scale: CGFloat = 1
        let size: CGSize
        var options: EffectOptions = []

        public func modifierMagnification(mainResolution: CGSize, modifierResolution: CGSize) -> CGFloat {
            let placed: CGSize = modifierResolution.subPixelPlace(in: mainResolution, placement: placement.sizePlacement)
            let placementScale: CGSize = placed / modifierResolution
            let transformScale: CGSize = (size / mainResolution) * scale
            guard transformScale.width > 0, transformScale.height > 0 else { return 0 }
            if rotation == .zero {
                return max(placementScale.width * transformScale.width, placementScale.height * transformScale.height)
            }
            // Rotation can bring either transformed axis onto the most stretched placement axis.
            return max(placementScale.width, placementScale.height) * max(transformScale.width, transformScale.height)
        }

        public func render(
            with main: Graphic,
            modifier: Graphic,
            mainResolution: CGSize,
            modifierResolution: CGSize,
            options: EffectOptions
        ) async throws -> Graphic {
            try await main.renderBlend(
                with: modifier, parameters: self, mainResolution: mainResolution,
                modifierResolution: modifierResolution, options: options
            )
        }
    }
}

// MARK: - Frame Blend

extension Graphic.Placement {

    func frameBlendSize(for frame: CGRect, at resolution: CGSize) -> CGSize {
        switch self {
        case .stretch:
            frame.size
        case .fit:
            resolution.pixelPlace(in: frame.size, placement: .fill)
        case .fill:
            resolution.pixelPlace(in: frame.size, placement: .fit)
        case .fixed:
            resolution
        }
    }
}
