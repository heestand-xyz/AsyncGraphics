//
//  Created by Anton Heestand on 2023-01-23.
//

import Foundation
import CoreVideo
import Metal
import TextureMap
import CoreMedia

extension Graphic {
    
    public enum BufferError: AGLocalizedError {
        
        case unsupportedType
        case cmSampleBufferGetImageBufferFailed

        public func errorResource(in locale: Locale) -> LocalizedStringResource {
            switch self {
            case .unsupportedType: return .ag("error.buffer.unsupportedType", locale: locale)
            case .cmSampleBufferGetImageBufferFailed: return .ag("error.buffer.cmSampleBufferGetImageBufferFailed", locale: locale)
            }
        }
    }
    
    public static func sendablePixelBuffer(_ sendablePixelBuffer: SendablePixelBuffer) throws -> Graphic {
        try pixelBuffer(sendablePixelBuffer.receive())
    }
    
    public static func pixelBuffer(_ pixelBuffer: CVPixelBuffer) throws -> Graphic {
        try texture(TextureMap.texture(pixelBuffer: pixelBuffer))
    }
    
    public static func sendableSampleBuffer(_ sendableSampleBuffer: SendableSampleBuffer) async throws -> Graphic {
        try await sampleBuffer(sendableSampleBuffer.receive())
    }
    
    public static func sampleBuffer(_ sampleBuffer: CMSampleBuffer) async throws -> Graphic {
        guard let pixelBuffer: CVPixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer)
        else { throw BufferError.cmSampleBufferGetImageBufferFailed }
        let osType: OSType = CVPixelBufferGetPixelFormatType(pixelBuffer)
        let isYUV: Bool = osType == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange || osType == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
        let isFullRange = osType == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
        if isYUV {
            let yTexture: MTLTexture = try TextureMap.texture(pixelBuffer: pixelBuffer, planeIndex: 0)
            let uvTexture: MTLTexture = try TextureMap.texture(pixelBuffer: pixelBuffer, planeIndex: 1)
            let yGraphic: Graphic = try .texture(yTexture)
            let uvGraphic: Graphic = try .texture(uvTexture)
            return try await .rgb(y: yGraphic, uv: uvGraphic, fullRange: isFullRange)
        } else {
            let texture: MTLTexture = try TextureMap.texture(pixelBuffer: pixelBuffer)
            var graphic: Graphic = try .texture(texture)
            let isGrayscale: Bool = osType == OSType(1278226488)
            if isGrayscale {
                graphic = try await graphic.channelMix(
                    green: .red,
                    blue: .red,
                    alpha: .one
                )
            }
            return graphic
        }
    }
}
