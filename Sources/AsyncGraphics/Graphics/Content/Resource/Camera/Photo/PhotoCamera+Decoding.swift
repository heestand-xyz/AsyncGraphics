//
//  PhotoCamera+Decoding.swift
//  AsyncGraphics
//
//  Created by Anton Heestand with AI on 2026-11-08.
//

#if os(iOS) || os(macOS)
import AVFoundation
import CoreImage
import Metal
import TextureMap
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

extension Graphic.PhotoCamera {
    func decodePhoto(_ data: Data, preserveHDR: Bool, position: AVCaptureDevice.Position) async throws -> Graphic {
        let graphic: Graphic
        if preserveHDR {
            guard let image: CIImage = CIImage(data: data, options: [
                .applyOrientationProperty: true,
                .expandToHDR: true
            ]) else {
                throw PhotoCameraError.noImageCapture
            }
            graphic = try await Graphic.linearHDRGraphic(from: image, name: "Photo")
        } else {
            guard let image: TMImage = TMImage(data: data) else { throw PhotoCameraError.noImageCapture }
            graphic = try await .image(image)
        }
        // Mirror in the final, oriented image space, for both single and bracketed
        // photos. Focus coordinates remain in the unmirrored capture space.
        return position == .front ? try await graphic.mirroredHorizontally() : graphic
    }
}
#endif
