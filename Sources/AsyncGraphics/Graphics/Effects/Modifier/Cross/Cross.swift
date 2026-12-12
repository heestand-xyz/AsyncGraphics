//
//  Created by Anton Heestand on 2022-04-19.
//

import CoreGraphics

extension Graphic {
    
    private struct CrossUniforms: Uniforms {
        let fraction: Float
        let modifierUVScale: SizeUniform
    }
    
    public func cross(
        with graphic: Graphic,
        fraction: CGFloat,
        placement: Placement = .fit,
        geometry: ModifierGeometry? = nil,
        options: EffectOptions = []
    ) async throws -> Graphic {
        
        try await Renderer.render(
            name: "Cross",
            shader: .name("cross"),
            graphics: [
                self,
                graphic
            ],
            uniforms: CrossUniforms(
                fraction: Float(fraction),
                modifierUVScale: placement.modifierUVScale(main: self, modifier: graphic, geometry: geometry)
            ),
            metadata: geometry?.metadata(for: self),
            options: options.colorRenderOptions
        )
    }
}
