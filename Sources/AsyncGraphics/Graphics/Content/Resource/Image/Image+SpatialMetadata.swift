import Foundation
import ImageIO

extension Graphic {

    /// Reads calibration representable by a rectified, centered stereo pinhole pair.
    public static func spatialMetadata(source: CGImageSource) -> SpatialGraphicMetadata? {
        let properties = CGImageSourceCopyProperties(source, nil) as? [CFString: Any]
        let groups = properties?[kCGImagePropertyGroups] as? [[CFString: Any]]
        guard let group = groups?.first(where: { ($0[kCGImagePropertyGroupType] as? String) == kCGImagePropertyGroupTypeStereoPair as String }),
              let left = group[kCGImagePropertyGroupImageIndexLeft] as? Int,
              let right = group[kCGImagePropertyGroupImageIndexRight] as? Int,
              let leftEye = spatialCamera(source: source, index: left),
              let rightEye = spatialCamera(source: source, index: right),
              abs(leftEye.fov - rightEye.fov) < 0.001,
              abs(leftEye.position[1] - rightEye.position[1]) < 0.00001,
              abs(leftEye.position[2] - rightEye.position[2]) < 0.00001,
              let disparity = group[kCGImagePropertyGroupImageDisparityAdjustment] as? Double else { return nil }
        let baseline: Double = (rightEye.position[0] - leftEye.position[0]) * 1000
        guard baseline.isFinite, baseline > 0, (-10000...10000).contains(disparity) else { return nil }
        return SpatialGraphicMetadata(baselineInMillimeters: baseline, horizontalFOV: leftEye.fov,
                                      disparityAdjustment: disparity / 10000)
    }

    private static func spatialCamera(source: CGImageSource, index: Int) -> (position: [Double], fov: Double)? {
        guard (0..<CGImageSourceGetCount(source)).contains(index),
              let props = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any],
              let width = props[kCGImagePropertyPixelWidth] as? Double,
              let height = props[kCGImagePropertyPixelHeight] as? Double,
              let heif = props[kCGImagePropertyHEIFDictionary] as? [CFString: Any],
              let camera = heif[kIIOMetadata_CameraModelKey] as? [CFString: Any],
              let matrix = camera[kIIOCameraModel_Intrinsics] as? [Double], matrix.count == 9,
              matrix[0] > 0, abs(matrix[0] - matrix[4]) < 0.01,
              abs(matrix[2] - width / 2) < 0.01, abs(matrix[5] - height / 2) < 0.01,
              let extrinsics = heif[kIIOMetadata_CameraExtrinsicsKey] as? [CFString: Any],
              let rotation = extrinsics[kIIOCameraExtrinsics_Rotation] as? [Double],
              rotation == [1, 0, 0, 0, 1, 0, 0, 0, 1],
              let position = extrinsics[kIIOCameraExtrinsics_Position] as? [Double], position.count == 3 else { return nil }
        return (position, 2 * atan(width / (2 * matrix[0])) * 180 / .pi)
    }
}
