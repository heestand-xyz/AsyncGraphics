//
//  Image+Stereoscopic.swift
//  AsyncGraphics
//
//  Created by a-heestand on 2025/01/24.
//

import Foundation
import TextureMap
import ImageIO
import UniformTypeIdentifiers

extension Graphic {
    enum StereoscopicError: String, AGLocalizedError {
        case imageSourceCreateFailed
        case imageSourcePropertiesNotFound
        case imageGroupsNotFound
        case imageStereoPairNotFound
        case imageStereoPropertiesNotFound
        case imageIsNotStereoscopic
        case imageNotFound
        case stereoscopicResolutionMismatch
        case failedToCreateStereoImage
        case invalidCalibration
        case failedToFinializeStereoImage

        func errorResource(in locale: Locale) -> LocalizedStringResource {
            switch self {
            case .imageSourceCreateFailed: return .ag("error.stereoscopic.imageSourceCreateFailed", locale: locale)
            case .imageSourcePropertiesNotFound: return .ag("error.stereoscopic.imageSourcePropertiesNotFound", locale: locale)
            case .imageGroupsNotFound: return .ag("error.stereoscopic.imageGroupsNotFound", locale: locale)
            case .imageStereoPairNotFound: return .ag("error.stereoscopic.imageStereoPairNotFound", locale: locale)
            case .imageStereoPropertiesNotFound: return .ag("error.stereoscopic.imageStereoPropertiesNotFound", locale: locale)
            case .imageIsNotStereoscopic: return .ag("error.stereoscopic.imageIsNotStereoscopic", locale: locale)
            case .imageNotFound: return .ag("error.stereoscopic.imageNotFound", locale: locale)
            case .stereoscopicResolutionMismatch: return .ag("error.stereoscopic.stereoscopicResolutionMismatch", locale: locale)
            case .failedToCreateStereoImage: return .ag("error.stereoscopic.failedToCreateStereoImage", locale: locale)
            case .invalidCalibration: return .ag("error.stereoscopic.invalidCalibration", locale: locale)
            case .failedToFinializeStereoImage: return .ag("error.stereoscopic.failedToFinializeStereoImage", locale: locale)
            }
        }
    }
    
    /// Spatial HEIC Data
    public static func stereoscopicImageData(
        leftGraphic: Graphic,
        rightGraphic: Graphic,
        spatialMetadata: SpatialGraphicMetadata? = .default,
        preserveAlpha: Bool = false
    ) async throws -> Data {
        guard leftGraphic.resolution == rightGraphic.resolution else {
            throw StereoscopicError.stereoscopicResolutionMismatch
        }
        if let spatialMetadata {
            guard spatialMetadata.baselineInMillimeters.isFinite, spatialMetadata.baselineInMillimeters > 0,
                  spatialMetadata.horizontalFOV > 0, spatialMetadata.horizontalFOV < 180,
                  (-1...1).contains(spatialMetadata.disparityAdjustment) else {
                throw StereoscopicError.invalidCalibration
            }
        }
        let leftCGImage = try await leftGraphic.cgImage
        let rightCGImage = try await rightGraphic.cgImage
        let destinationProperties: [CFString: Any] = [
            kCGImagePropertyPrimaryImage: 0
        ]
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            data,
            UTType.heic.identifier as CFString,
            2,
            destinationProperties as CFDictionary
        ) else {
            throw StereoscopicError.failedToCreateStereoImage
        }
        CGImageDestinationAddImage(
            destination,
            leftCGImage,
            stereoscopicProperties(
                isLeft: true,
                with: spatialMetadata,
                preserveAlpha: preserveAlpha,
                at: leftGraphic.resolution
            ) as CFDictionary
        )
        CGImageDestinationAddImage(
            destination,
            rightCGImage,
            stereoscopicProperties(
                isLeft: false,
                with: spatialMetadata,
                preserveAlpha: preserveAlpha,
                at: rightGraphic.resolution
            ) as CFDictionary
        )
        guard CGImageDestinationFinalize(destination) else {
            throw StereoscopicError.failedToFinializeStereoImage
        }
        return data as Data
    }
    
    private static func stereoscopicProperties(
        isLeft: Bool,
        with spatialMetadata: SpatialGraphicMetadata?,
        preserveAlpha: Bool,
        at resolution: CGSize
    ) -> [CFString: Any] {
        var group: [CFString: Any] = [
            kCGImagePropertyGroupIndex: 0,
            kCGImagePropertyGroupType: kCGImagePropertyGroupTypeStereoPair,
            (isLeft ? kCGImagePropertyGroupImageIsLeftImage : kCGImagePropertyGroupImageIsRightImage): true
        ]
        guard let spatialMetadata else {
            return [kCGImagePropertyGroups: group, kCGImagePropertyHasAlpha: preserveAlpha]
        }
        group[kCGImagePropertyGroupImageDisparityAdjustment] = Int(spatialMetadata.disparityAdjustment * 10_000)
        let identityRotation: [Double] = [
            1, 0, 0,
            0, 1, 0,
            0, 0, 1
        ]
        let baselineInMeters = spatialMetadata.baselineInMillimeters / 1000.0
        let leftPosition: [Double] = [0, 0, 0]
        let rightPosition: [Double] = [baselineInMeters, 0, 0]
        let position = isLeft ? leftPosition : rightPosition
        let intrinsics = intrinsics(fov: spatialMetadata.horizontalFOV, at: resolution)
        return [
            kCGImagePropertyGroups: group,
            kCGImagePropertyHEIFDictionary: [
                kIIOMetadata_CameraExtrinsicsKey: [
                    kIIOCameraExtrinsics_Position: position,
                    kIIOCameraExtrinsics_Rotation: identityRotation
                ],
                kIIOMetadata_CameraModelKey: [
                    kIIOCameraModel_Intrinsics: intrinsics,
                    kIIOCameraModel_ModelType: kIIOCameraModelType_SimplifiedPinhole
                ]
            ],
            kCGImagePropertyHasAlpha: preserveAlpha
        ]
    }
    
    private static func intrinsics(fov: Double, at resolution: CGSize) -> [Double] {
        let horizontalFOVInRadians = fov / 180.0 * .pi
        let focalLengthX = (resolution.width * 0.5) / (tan(horizontalFOVInRadians * 0.5))
        let focalLengthY = focalLengthX
        let principalPointX = 0.5 * resolution.width
        let principalPointY = 0.5 * resolution.height
        return [
            focalLengthX, 0, principalPointX,
            0, focalLengthY, principalPointY,
            0, 0, 1
        ]
    }
    
    public static func isStereoscopicImage(url: URL) -> Bool {
        guard let imageSource: CGImageSource = CGImageSourceCreateWithURL(url as CFURL, nil) else { return false }
        return isStereoscopic(source: imageSource)
    }
    
    public static func isStereoscopic(image: TMImage) -> Bool {
        guard let cgImage: CGImage = image.cgImage else { return false }
        guard let imageSource: CGImageSource = try? TextureMap.cgImageSource(cgImage: cgImage) else { return false }
        return isStereoscopic(source: imageSource)
    }
    
    public static func isStereoscopic(source: CGImageSource) -> Bool {
        let imageCount: Int = CGImageSourceGetCount(source)
        guard imageCount >= 2 else { return false }
        guard let properties = CGImageSourceCopyProperties(source, nil) as? [CFString: Any] else {
            return false
        }
        guard let groups = properties[kCGImagePropertyGroups] as? [[CFString: Any]] else {
            return false
        }
        guard let stereoGroup = groups.first(where: {
            ($0[kCGImagePropertyGroupType] as? String) == (kCGImagePropertyGroupTypeStereoPair as String)
        }) else {
            return false
        }
        guard stereoGroup[kCGImagePropertyGroupImageIndexLeft] as? Int != nil,
              stereoGroup[kCGImagePropertyGroupImageIndexRight] as? Int != nil else {
            return false
        }
        return true
    }
    
    public static func stereoscopicGraphics(url: URL) async throws -> (left: Graphic, right: Graphic) {
        let (leftImage, rightImage): (TMImage, TMImage) = try stereoscopicImages(url: url)
        let (leftSendableImage, rightSendableImage): (TMSendableImage, TMSendableImage) = (leftImage.send(), rightImage.send())
        async let (leftGraphic, rightGraphic): (Graphic, Graphic) = (.image(sendable: leftSendableImage), .image(sendable: rightSendableImage))
        return try await (leftGraphic, rightGraphic)
    }
    
    public static func stereoscopicGraphics(image: TMImage) async throws -> (left: Graphic, right: Graphic) {
        let (leftImage, rightImage): (TMImage, TMImage) = try stereoscopicImages(image: image)
        let (leftSendableImage, rightSendableImage): (TMSendableImage, TMSendableImage) = (leftImage.send(), rightImage.send())
        async let (leftGraphic, rightGraphic): (Graphic, Graphic) = (.image(sendable: leftSendableImage), .image(sendable: rightSendableImage))
        return try await (leftGraphic, rightGraphic)
    }
    
    public static func stereoscopicGraphics(
        source: CGImageSource,
        imageOrientation: CGImagePropertyOrientation? = nil
    ) async throws -> (left: Graphic, right: Graphic) {
        let (leftImage, rightImage): (TMImage, TMImage) = try stereoscopicImages(source: source)
        let (leftSendableImage, rightSendableImage): (TMSendableImage, TMSendableImage) = (leftImage.send(), rightImage.send())
        async let (leftGraphicTask, rightGraphicTask): (Graphic, Graphic) = (.image(sendable: leftSendableImage), .image(sendable: rightSendableImage))
        var (leftGraphic, rightGraphic): (Graphic, Graphic) = try await (leftGraphicTask, rightGraphicTask)
        if let imageOrientation {
            leftGraphic = try await leftGraphic.oriented(imageOrientation)
            rightGraphic = try await rightGraphic.oriented(imageOrientation)
        }
        return (leftGraphic, rightGraphic)
    }
    
    private func oriented(_ imageOrientation: CGImagePropertyOrientation) async throws -> Graphic {
        switch imageOrientation {
        case .up:
            self
        case .upMirrored:
            try await mirroredHorizontally()
        case .down:
            try await rotated(.degrees(180))
        case .downMirrored:
            try await rotated(.degrees(180))
                .mirroredHorizontally()
        case .right:
            try await rotatedLeft()
        case .rightMirrored:
            try await rotatedLeft()
                .mirroredHorizontally()
        case .left:
            try await rotatedRight()
        case .leftMirrored:
            try await rotatedRight()
                .mirroredHorizontally()
        }
    }
    
    public static func stereoscopicImages(url: URL) throws -> (left: TMImage, right: TMImage) {
        let imageSource: CGImageSource = try TextureMap.cgImageSource(url: url)
        return try stereoscopicImages(source: imageSource)
    }
    
    public static func stereoscopicImages(image: TMImage) throws -> (left: TMImage, right: TMImage) {
        guard let cgImage: CGImage = image.cgImage else {
            throw StereoscopicError.imageNotFound
        }
        let imageSource: CGImageSource = try TextureMap.cgImageSource(cgImage: cgImage)
        return try stereoscopicImages(source: imageSource)
    }
    
    public static func stereoscopicImages(source: CGImageSource) throws -> (left: TMImage, right: TMImage) {
        let imageCount: Int = CGImageSourceGetCount(source)
        guard imageCount >= 2 else {
            throw StereoscopicError.imageIsNotStereoscopic
        }
        guard let properties = CGImageSourceCopyProperties(source, nil) as? [CFString: Any] else {
            throw StereoscopicError.imageSourcePropertiesNotFound
        }
        guard let groups = properties[kCGImagePropertyGroups] as? [[CFString: Any]] else {
            throw StereoscopicError.imageGroupsNotFound
        }
        guard let stereoGroup = groups.first(where: {
            ($0[kCGImagePropertyGroupType] as? String) == (kCGImagePropertyGroupTypeStereoPair as String)
        }) else {
            throw StereoscopicError.imageStereoPairNotFound
        }
        guard let leftIndex = stereoGroup[kCGImagePropertyGroupImageIndexLeft] as? Int,
              let rightIndex = stereoGroup[kCGImagePropertyGroupImageIndexRight] as? Int,
              let leftCGImage = CGImageSourceCreateImageAtIndex(source, leftIndex, nil),
              let rightCGImage = CGImageSourceCreateImageAtIndex(source, rightIndex, nil) else {
            throw StereoscopicError.imageStereoPropertiesNotFound
        }
        let leftImage = try TextureMap.image(cgImage: leftCGImage)
        let rightImage = try TextureMap.image(cgImage: rightCGImage)
        return (leftImage, rightImage)
    }
}
