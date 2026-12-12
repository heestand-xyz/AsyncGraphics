//
//  Created by Anton Heestand on 2022-04-06.
//

import CoreGraphics
import Metal
import PixelColor

extension Graphic {
    
    private struct DisplaceUniforms: Uniforms {
        let offset: Float
        let origin: PointUniform
        let modifierUVScale: SizeUniform
    }
    
    public func displaced(
        with graphic: Graphic,
        offset: CGFloat,
        origin: PixelColor = .rawGray,
        placement: Placement = .fill,
        geometry: ModifierGeometry? = nil,
        options: EffectOptions = []
    ) async throws -> Graphic {
        
        let relativeOffset: CGFloat = offset / (geometry?.mainResolution ?? resolution).height
        
        return try await Renderer.render(
            name: "Displace",
            shader: .name("displace"),
            graphics: [
                self,
                graphic
            ],
            uniforms: DisplaceUniforms(
                offset: Float(relativeOffset),
                origin: PointUniform(
                    x: Float(origin.red),
                    y: Float(origin.green)
                ),
                modifierUVScale: placement.modifierUVScale(main: self, modifier: graphic, geometry: geometry)
            ),
            metadata: geometry?.metadata(for: self),
            options: options.spatialRenderOptions
        )
    }
}
