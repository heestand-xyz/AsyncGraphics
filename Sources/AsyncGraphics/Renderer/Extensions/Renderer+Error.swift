//
//  Created by Anton Heestand on 2022-09-12.
//

import Foundation

extension Renderer {
    
    enum RendererError: AGLocalizedError {
        
        case metalLibraryNotFound
        case badMetadata
        case failedToMakeVertexQuadBuffer
        case shaderFunctionNotFound(name: String)
        case failedToMakeCommandBuffer
        case failedToMakeCommandEncoder
        case failedToMakeCommandQueue
        case failedToMakeSampler
        case failedToMakeUniformBuffer
        case failedToMakeArrayUniformBuffer
        case failedToMakeVertexUniformBuffer
        case failedToMakeComputeCommandEncoder
        case graphic3dIsCurrentlyOnlySupportedOnMacOS
        case noTargetTextureFound

        func errorResource(in locale: Locale) -> LocalizedStringResource {
            switch self {
            case .metalLibraryNotFound: return .ag("error.renderer.metalLibraryNotFound", locale: locale)
            case .badMetadata: return .ag("error.renderer.badMetadata", locale: locale)
            case .failedToMakeVertexQuadBuffer: return .ag("error.renderer.failedToMakeVertexQuadBuffer", locale: locale)
            case .shaderFunctionNotFound(let name):
                return LocalizedStringResource(
                    "error.renderer.shaderFunctionNotFound", defaultValue: "The Metal shader function “\(name)” could not be found.",
                    locale: locale, bundle: .atURL(Bundle.module.bundleURL)
                )
            case .failedToMakeCommandBuffer: return .ag("error.renderer.failedToMakeCommandBuffer", locale: locale)
            case .failedToMakeCommandEncoder: return .ag("error.renderer.failedToMakeCommandEncoder", locale: locale)
            case .failedToMakeCommandQueue: return .ag("error.renderer.failedToMakeCommandQueue", locale: locale)
            case .failedToMakeSampler: return .ag("error.renderer.failedToMakeSampler", locale: locale)
            case .failedToMakeUniformBuffer: return .ag("error.renderer.failedToMakeUniformBuffer", locale: locale)
            case .failedToMakeArrayUniformBuffer: return .ag("error.renderer.failedToMakeArrayUniformBuffer", locale: locale)
            case .failedToMakeVertexUniformBuffer: return .ag("error.renderer.failedToMakeVertexUniformBuffer", locale: locale)
            case .failedToMakeComputeCommandEncoder: return .ag("error.renderer.failedToMakeComputeCommandEncoder", locale: locale)
            case .graphic3dIsCurrentlyOnlySupportedOnMacOS: return .ag("error.renderer.graphic3dIsCurrentlyOnlySupportedOnMacOS", locale: locale)
            case .noTargetTextureFound: return .ag("error.renderer.noTargetTextureFound", locale: locale)
            }
        }
    }
}
