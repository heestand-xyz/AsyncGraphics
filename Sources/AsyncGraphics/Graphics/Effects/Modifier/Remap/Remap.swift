//
//  Created by Anton Heestand on 2022-04-06.
//

import CoreGraphics
import Metal
import PixelColor

extension Graphic {
    
    private struct RemapUniforms: Uniforms {
        var thing: Bool = false
    }
    
    public func remap(
        with graphic: Graphic,
        resolution: CGSize? = nil,
        options: EffectOptions = []
    ) async throws -> Graphic {
        
        try await Renderer.render(
            name: "Remap",
            shader: .name("remap"),
            graphics: [
                graphic,
                self
            ],
            uniforms: RemapUniforms(),
            metadata: resolution.map { Renderer.Metadata(resolution: $0, colorSpace: graphic.colorSpace, bits: graphic.bits) },
            options: options.spatialRenderOptions
        )
    }
}
