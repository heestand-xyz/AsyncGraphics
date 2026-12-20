import Foundation
import Vision
import TextureMap

extension Graphic {
    
    enum PersonSegmentationError: AGLocalizedError {
        case noResults

        func errorResource(in locale: Locale) -> LocalizedStringResource {
            switch self {
            case .noResults: return .ag("error.personSegmentation.noResults", locale: locale)
            }
        }
    }

    /// Remove the background of the current ``Graphic``
    public func personSegmentation() async throws -> Graphic {
        try await blended(with: rawPersonSegmentationMask(),
                          blendingMode: .multiply,
                          placement: .stretch)
    }
    
    /// Person segmentation mask.
    public func personSegmentationMask() async throws -> Graphic {
        
        try await rawPersonSegmentationMask()
            .resized(to: resolution, placement: .stretch)
    }
    
    /// Raw person segmentation mask without resizing resolution of result.
    public func rawPersonSegmentationMask() async throws -> Graphic {
        
        let cgImage: CGImage = try await cgImage
        
        let maskPixelBuffer: SendablePixelBuffer = try await withCheckedThrowingContinuation { continuation in
           
            let request = VNGeneratePersonSegmentationRequest { (request, error) in
                
                guard error == nil else {
                    // Continuation returns later.
                    return
                }

                guard let observation = request.results?.first as? VNPixelBufferObservation else {
                    continuation.resume(throwing: PersonSegmentationError.noResults)
                    return
                }
                
                continuation.resume(returning: observation.pixelBuffer.send())
            }

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
        let maskGraphic: Graphic = try await .pixelBuffer(maskPixelBuffer.receive())
            .channelMix(green: .red, blue: .red, alpha: .red)
        
        return maskGraphic
    }
}
