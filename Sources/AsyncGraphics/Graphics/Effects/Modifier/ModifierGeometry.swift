import CoreGraphics
import CoreGraphicsExtensions

extension Graphic {

    /// Placement and spatial values use the original canvas even when the textures have different preview scales.
    public struct ModifierGeometry: Sendable {
        let mainResolution: CGSize
        let modifierResolution: CGSize
        let outputResolution: CGSize

        public init(mainResolution: CGSize, modifierResolution: CGSize, outputResolution: CGSize) {
            self.mainResolution = mainResolution
            self.modifierResolution = modifierResolution
            self.outputResolution = outputResolution
        }

        func metadata(for main: Graphic) -> Renderer.Metadata {
            Renderer.Metadata(resolution: outputResolution, colorSpace: main.colorSpace, bits: main.bits)
        }
    }
}

// MARK: - Placement

extension Graphic.Placement {

    func modifierUVScale(main: Graphic, modifier: Graphic, geometry: Graphic.ModifierGeometry?) -> SizeUniform {
        let canvas: CGSize = geometry?.mainResolution ?? main.resolution
        let source: CGSize = geometry?.modifierResolution ?? modifier.resolution
        return (canvas / source.subPixelPlace(in: canvas, placement: sizePlacement)).uniform
    }
}
