//
//  Created by Anton Heestand on 2022-04-13.
//

import Foundation
import Metal
import TextureMap

extension Graphic {
    
    public enum TextureError: AGLocalizedError {
        
        case unsupportedType

        public func errorResource(in locale: Locale) -> LocalizedStringResource {
            switch self {
            case .unsupportedType: return .ag("error.texture.unsupportedType", locale: locale)
            }
        }
    }
    
    public static func texture(_ texture: MTLTexture) throws -> Graphic {
        
        guard texture.textureType == .type2D else {
            throw TextureError.unsupportedType
        }
        
        let bits = try TMBits(texture: texture)
        
        return Graphic(name: "Texture", texture: texture, bits: bits, colorSpace: .sRGB)
    }
}
