//
//  Created by Anton Heestand on 2022-04-03.
//

import Metal
import SwiftUI
import CoreGraphicsExtensions

extension Graphic {
    
    public static func mask(
        foreground foregroundGraphic: Graphic,
        background backgroundGraphic: Graphic,
        mask maskGraphic: Graphic,
        placement: Placement = .fit,
        referenceResolutions: (foreground: CGSize, background: CGSize, mask: CGSize)? = nil,
        options: EffectOptions = []
    ) async throws -> Graphic {
        
        let alphaGraphic = try await maskGraphic.luminanceToAlpha()
        
        let graphic = try await alphaGraphic.blended(
            with: foregroundGraphic, blendingMode: .multiply, placement: placement,
            referenceResolutions: referenceResolutions.map { ($0.mask, $0.foreground) }
        )
        
        return try await backgroundGraphic.blended(
            with: graphic, blendingMode: .over, placement: placement,
            referenceResolutions: referenceResolutions.map { ($0.background, $0.mask) }
        )
    }
}
