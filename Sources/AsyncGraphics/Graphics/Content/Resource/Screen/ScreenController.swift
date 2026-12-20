//
//  Created by Anton Heestand on 2022-04-27.
//

#if os(macOS)

import Foundation
import Metal
@preconcurrency import AVKit

// TODO: Update to ScreenCaptureKit

final class ScreenController: NSObject, Sendable {
    
    enum ScreenError: AGLocalizedError {
        
        case indexOutOfBounds
        case inputCanNotBeCreated
        case inputCanNotBeAdded
        case outputCanNotBeAdded
        case sessionPresetCanNotBeSet

        func errorResource(in locale: Locale) -> LocalizedStringResource {
            switch self {
            case .indexOutOfBounds: return .ag("error.screen.indexOutOfBounds", locale: locale)
            case .inputCanNotBeCreated: return .ag("error.screen.inputCanNotBeCreated", locale: locale)
            case .inputCanNotBeAdded: return .ag("error.screen.inputCanNotBeAdded", locale: locale)
            case .outputCanNotBeAdded: return .ag("error.screen.outputCanNotBeAdded", locale: locale)
            case .sessionPresetCanNotBeSet: return .ag("error.screen.sessionPresetCanNotBeSet", locale: locale)
            }
        }
    }
    
    @MainActor
    var graphicsHandler: ((Graphic) -> ())?
        
    private let captureSession: AVCaptureSession
    private let videoOutput: AVCaptureVideoDataOutput
    
    init(index: Int) throws {
        
        guard NSScreen.screens.indices.contains(index) else {
            throw ScreenError.indexOutOfBounds
        }
        let screen = NSScreen.screens[index]
        
        let screenNumberKey = NSDeviceDescriptionKey(rawValue: "NSScreenNumber")
        let id = screen.deviceDescription[screenNumberKey] as! CGDirectDisplayID
        
        guard let input = AVCaptureScreenInput(displayID: id) else {
            throw ScreenError.inputCanNotBeCreated
        }
        
        captureSession = AVCaptureSession()
        
        guard captureSession.canAddInput(input) else {
            throw ScreenError.inputCanNotBeAdded
        }
        captureSession.addInput(input)
        
        videoOutput = AVCaptureVideoDataOutput()
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        let queue = DispatchQueue(label: "async-graphics.screen")
        
        guard captureSession.canAddOutput(videoOutput) else {
            throw ScreenError.outputCanNotBeAdded
        }
        captureSession.addOutput(videoOutput)

        super.init()
        
        videoOutput.setSampleBufferDelegate(self, queue: queue)

        captureSession.startRunning()
    }
    
    deinit {
        captureSession.stopRunning()
    }
    
    func cancel() {
        captureSession.stopRunning()
    }
}

extension ScreenController: AVCaptureVideoDataOutputSampleBufferDelegate {
 
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        
        guard let pixelBuffer: CVPixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer),
              let texture: MTLTexture = try? pixelBuffer.texture(),
              let graphic: Graphic = try? .texture(texture)
        else { return }
    
        Task { @MainActor in
            graphicsHandler?(graphic)
        }
    }
}

#endif
