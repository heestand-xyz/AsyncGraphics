import CoreImage
import ImageIO
import Metal
import TextureMap
import UniformTypeIdentifiers

extension Graphic {

    private static let hdrImageContext = CIContext(mtlDevice: Renderer.metalDevice)

    static func hdrHEIFImage(data: Data, options: ImageOptions) throws -> CIImage? {
        guard let source: CGImageSource = CGImageSourceCreateWithData(data as CFData, nil),
              let type: String = CGImageSourceGetType(source) as String?,
              type == UTType.heic.identifier || type == UTType.heif.identifier else { return nil }

        guard let image = CIImage(data: data, options: [
            .expandToHDR: true,
            .applyOrientationProperty: options.contains(.orientationCorrection)
        ]) else { throw ImageError.imageDataCorrupt }

        if let colorSpace: CGColorSpace = image.colorSpace, CGColorSpaceUsesITUR_2100TF(colorSpace) {
            return image
        }
        // A gain map can expand an SDR base image into a linear HDR image.
        if #available(iOS 18.0, macOS 15.0, tvOS 18.0, visionOS 2.0, *), image.contentHeadroom > 1 {
            return image
        }
        return nil
    }

    static func linearHDRGraphic(from image: CIImage, name: String) async throws -> Graphic {
        let texture: MTLTexture = try .empty(resolution: image.extent.size, bits: ._16, usage: .write)
        let colorSpace: CGColorSpace = CGColorSpace(name: CGColorSpace.extendedLinearDisplayP3)!
        hdrImageContext.render(image, to: texture, commandBuffer: nil, bounds: image.extent, colorSpace: colorSpace)
        let graphic = Graphic(name: name, texture: texture, bits: ._16, colorSpace: .linearDisplayP3)
        // Core Image and Graphic have opposite vertical origins.
        return try await graphic.mirroredVertically()
    }
}
