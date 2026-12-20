//
//  Created by Anton Heestand on 2022-04-13.
//

import Foundation
import Metal
import TextureMap

extension Graphic3D {
    
    public enum Texture3DError: AGLocalizedError {
        
        case unsupportedType

        public func errorResource(in locale: Locale) -> LocalizedStringResource {
            switch self {
            case .unsupportedType: return .ag("error.texture3D.unsupportedType", locale: locale)
            }
        }
    }
    
    public static func texture(_ texture: MTLTexture) throws -> Graphic3D {
        try self.texture(texture, colorSpace: .sRGB)
    }

    public static func texture(_ texture: MTLTexture, colorSpace: TMColorSpace) throws -> Graphic3D {
        
        guard texture.textureType == .type3D else {
            throw Texture3DError.unsupportedType
        }
        
        let bits = try TMBits(texture: texture)
        
        return Graphic3D(name: "Texture", texture: texture, bits: bits, colorSpace: colorSpace)
    }
}
