//
//  PhotoCameraError.swift
//  AsyncGraphics
//
//  Created by Anton Heestand with AI on 2026-11-08.
//

#if os(iOS) || os(macOS)
import Foundation

extension Graphic.PhotoCamera {
    public enum PhotoCameraError: AGLocalizedError {
        case sessionPresetNotSupported
        case canNotAddOutput
        case canNotAddInput
        case captureSessionNotFound
        case outputNotFound
        case inputNotFound
        case captureDeviceInputFailure(any Error)
        case captureDeviceNotFound
        case imageConversionToGraphicFailed(any Error)
        case configureOfCameraFailed
        case noImageCapture
        case captureFailed(any Error)
        case cancelled
        case alreadyCapturing
        case cameraNotAuthorized
        case captureSessionNotRunning
        case captureTimedOut
        case photoCodecNotSupported
        case captureConnectionNotFound
        case captureOrientationNotSupported
        case invalidFocusPoint
        case focusPointNotSupported
        case autoFocusNotSupported
        case focusLockNotSupported
        case focusTimedOut
        case exposureTimedOut
        case captureReadinessTimedOut
        case invalidExposureOffsets
        case tooManyBracketedPhotos(maximum: Int)
        case bracketedCaptureNotSupported
        case deliveryFailed(any Error)

        public func errorResource(in locale: Locale) -> LocalizedStringResource {
            switch self {
            case .sessionPresetNotSupported: return .ag("error.photoCamera.sessionPresetNotSupported", locale: locale)
            case .canNotAddOutput: return .ag("error.photoCamera.canNotAddOutput", locale: locale)
            case .canNotAddInput: return .ag("error.photoCamera.canNotAddInput", locale: locale)
            case .captureSessionNotFound: return .ag("error.photoCamera.captureSessionNotFound", locale: locale)
            case .outputNotFound: return .ag("error.photoCamera.outputNotFound", locale: locale)
            case .inputNotFound: return .ag("error.photoCamera.inputNotFound", locale: locale)
            case .captureDeviceInputFailure(let error):
                let detail: String = (error as? any AGLocalizedError)?.description(in: locale) ?? error.localizedDescription
                return LocalizedStringResource(
                    "error.photoCamera.captureDeviceInputFailure", defaultValue: "The camera input could not be opened. \(detail)",
                    locale: locale, bundle: .atURL(Bundle.module.bundleURL)
                )
            case .captureDeviceNotFound: return .ag("error.photoCamera.captureDeviceNotFound", locale: locale)
            case .imageConversionToGraphicFailed(let error):
                let detail: String = (error as? any AGLocalizedError)?.description(in: locale) ?? error.localizedDescription
                return LocalizedStringResource(
                    "error.photoCamera.imageConversionToGraphicFailed", defaultValue: "The captured photo could not be decoded. \(detail)",
                    locale: locale, bundle: .atURL(Bundle.module.bundleURL)
                )
            case .configureOfCameraFailed: return .ag("error.photoCamera.configureOfCameraFailed", locale: locale)
            case .noImageCapture: return .ag("error.photoCamera.noImageCapture", locale: locale)
            case .captureFailed(let error):
                let detail: String = (error as? any AGLocalizedError)?.description(in: locale) ?? error.localizedDescription
                return LocalizedStringResource(
                    "error.photoCamera.captureFailed", defaultValue: "The photo could not be captured. \(detail)",
                    locale: locale, bundle: .atURL(Bundle.module.bundleURL)
                )
            case .cancelled: return .ag("error.photoCamera.cancelled", locale: locale)
            case .alreadyCapturing: return .ag("error.photoCamera.alreadyCapturing", locale: locale)
            case .cameraNotAuthorized: return .ag("error.photoCamera.cameraNotAuthorized", locale: locale)
            case .captureSessionNotRunning: return .ag("error.photoCamera.captureSessionNotRunning", locale: locale)
            case .captureTimedOut: return .ag("error.photoCamera.captureTimedOut", locale: locale)
            case .photoCodecNotSupported: return .ag("error.photoCamera.photoCodecNotSupported", locale: locale)
            case .captureConnectionNotFound: return .ag("error.photoCamera.captureConnectionNotFound", locale: locale)
            case .captureOrientationNotSupported: return .ag("error.photoCamera.captureOrientationNotSupported", locale: locale)
            case .invalidFocusPoint: return .ag("error.photoCamera.invalidFocusPoint", locale: locale)
            case .focusPointNotSupported: return .ag("error.photoCamera.focusPointNotSupported", locale: locale)
            case .autoFocusNotSupported: return .ag("error.photoCamera.autoFocusNotSupported", locale: locale)
            case .focusLockNotSupported: return .ag("error.photoCamera.focusLockNotSupported", locale: locale)
            case .focusTimedOut: return .ag("error.photoCamera.focusTimedOut", locale: locale)
            case .exposureTimedOut: return .ag("error.photoCamera.exposureTimedOut", locale: locale)
            case .captureReadinessTimedOut: return .ag("error.photoCamera.captureReadinessTimedOut", locale: locale)
            case .invalidExposureOffsets: return .ag("error.photoCamera.invalidExposureOffsets", locale: locale)
            case .tooManyBracketedPhotos(let maximum):
                return LocalizedStringResource(
                    "error.photoCamera.tooManyBracketedPhotos", defaultValue: "This camera supports up to \(maximum) shots per bracket. Reduce the number of exposure offsets.",
                    locale: locale, bundle: .atURL(Bundle.module.bundleURL)
                )
            case .bracketedCaptureNotSupported: return .ag("error.photoCamera.bracketedCaptureNotSupported", locale: locale)
            case .deliveryFailed(let error):
                let detail: String = (error as? any AGLocalizedError)?.description(in: locale) ?? error.localizedDescription
                return LocalizedStringResource(
                    "error.photoCamera.deliveryFailed", defaultValue: "The captured photo could not be delivered. \(detail)",
                    locale: locale, bundle: .atURL(Bundle.module.bundleURL)
                )
            }
        }
    }
}
#endif
