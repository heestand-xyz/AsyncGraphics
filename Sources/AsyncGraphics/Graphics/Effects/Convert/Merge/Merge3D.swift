//
//  Created by Anton Heestand on 2022-04-13.
//

import Foundation
import TextureMap
import Metal

enum ArrayMergeError: AGLocalizedError {
    
    case emptyArray

    func errorResource(in locale: Locale) -> LocalizedStringResource {
        switch self {
        case .emptyArray: return .ag("error.arrayMerge.emptyArray", locale: locale)
        }
    }
}

extension Array where Element == Graphic {
    
    public func merge() async throws -> Graphic3D {
        
        guard !isEmpty else {
            throw ArrayMergeError.emptyArray
        }
        
        let texture: MTLTexture = try await map(\.texture).texture(type: .type3D)
        
        return Graphic3D(name: "Merge", texture: texture, bits: first!.bits, colorSpace: first!.colorSpace)
    }
}
