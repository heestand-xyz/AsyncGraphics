//
//  Created by Anton Heestand on 2022-04-20.
//

import Foundation
import CoreGraphics

extension Graphic {
    
    public enum DirectMetalError: AGLocalizedError {
        
        case metalFileNotFound

        public func errorResource(in locale: Locale) -> LocalizedStringResource {
            switch self {
            case .metalFileNotFound: return .ag("error.metal.metalFileNotFound", locale: locale)
            }
        }
    }
    
    /// Metal Shader Code with one input
    ///
    /// Get the resolution of the input texture.
    /// ```
    /// uint width = texture.get_width();
    /// uint height = texture.get_height();
    /// ```
    ///
    /// Return a `float4` color:
    /// ```
    /// return color * 2.0;
    /// ```
    ///
    /// Sample a `float4` color:
    /// ```
    /// return texture.sample(sampler, float2(u, v));
    /// ```
    ///
    /// Available variables are:  `sampler`, `texture`, `u`, `v`, `uv`, `color`.
    public func metal(
        code: String,
        resolution: CGSize? = nil,
        options: EffectOptions = []
    ) async throws -> Graphic {
        
        guard let metalBaseURL = Bundle.module.url(forResource: "DirectMetal.metal", withExtension: "txt") else {
            throw DirectMetalError.metalFileNotFound
        }
        
        let metalBaseCode = try String(contentsOf: metalBaseURL)
        
        let metalCode = metalBaseCode
            .replacingOccurrences(of: "/*<code>*/", with: code)
            .replacingOccurrences(of: "return 0;", with: "")
        
        return try await Renderer.render(
            name: "Metal",
            shader: .code(metalCode, name: "directMetal"),
            graphics: [self],
            metadata: Renderer.Metadata(
                resolution: resolution ?? self.resolution,
                colorSpace: colorSpace,
                bits: bits
            ),
            options: options.spatialRenderOptions
        )
    }
}
