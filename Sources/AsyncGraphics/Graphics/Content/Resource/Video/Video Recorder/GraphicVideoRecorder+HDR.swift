//
//  GraphicVideoRecorder+HDR.swift
//  AsyncGraphics
//
//  Created by Anton Heestand with AI on 2026-12-22.
//

@preconcurrency import AVFoundation
import CoreImage

extension GraphicVideoRecorder {
    static let hdrColorProperties: [String: String] = [
        AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_2020,
        AVVideoTransferFunctionKey: AVVideoTransferFunction_SMPTE_ST_2084_PQ,
        AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_2020
    ]

    private static let hdrContext = CIContext(mtlDevice: Renderer.metalDevice, options: [
        .cacheIntermediates: false,
        .outputPremultiplied: false
    ])
    private static let pq = CGColorSpace(name: CGColorSpace.itur_2100_PQ)!

    static func hdrPixelBuffer(for graphic: Graphic, adaptor: AVAssetWriterInputPixelBufferAdaptor) throws -> CVPixelBuffer {
        let source: CGColorSpace = GraphicLayerColorSpace.source(for: graphic, extendedDynamicRange: true)
        guard let image = CIImage(mtlTexture: graphic.texture, options: [.colorSpace: source]),
              let pool = adaptor.pixelBufferPool else { throw RecordError.appendFailed }
        var buffer: CVPixelBuffer?
        guard CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer) == kCVReturnSuccess,
              let buffer else { throw RecordError.appendFailed }

        // Metal's first row is the top of the frame. Core Image uses a bottom-left origin.
        let frame: CIImage = image.oriented(.downMirrored)
        hdrContext.render(frame, to: buffer, bounds: frame.extent, colorSpace: pq)
        CVBufferSetAttachment(buffer, kCVImageBufferColorPrimariesKey, kCVImageBufferColorPrimaries_ITU_R_2020, .shouldPropagate)
        CVBufferSetAttachment(buffer, kCVImageBufferTransferFunctionKey, kCVImageBufferTransferFunction_SMPTE_ST_2084_PQ, .shouldPropagate)
        CVBufferSetAttachment(buffer, kCVImageBufferYCbCrMatrixKey, kCVImageBufferYCbCrMatrix_ITU_R_2020, .shouldPropagate)
        return buffer
    }
}
