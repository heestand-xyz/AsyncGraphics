//
//  Created by Anton Heestand on 2022-05-03.
//

@preconcurrency import AVFoundation
import Foundation
import TextureMap

@available(*, deprecated, renamed: "GraphicVideoRecorder")
public typealias GraphicRecorder = GraphicVideoRecorder

/// Record graphics to a video over time
///
/// First call ``start()``.
///
/// Call ``append(graphic:)`` over time.
///
/// When done, call ``stop()-4i1ev``.
///
/// > All appended ``Graphic``s need to have the same resolution.
public actor GraphicVideoRecorder: GraphicVideoRecordable {
    
    struct AV: @unchecked Sendable {
        let writer: AVAssetWriter
        let input: AVAssetWriterInput
        let adaptor: AVAssetWriterInputPixelBufferAdaptor
        let url: URL
        let hdr: Bool
    }
    var av: AV?
    
    private let fps: Double?
    private let kbps: Int
    
    public enum VideoCodec: String, CaseIterable, Sendable {
        case h264
        case proRes
        case hevc
        public var type: AVVideoCodecType {
            switch self {
            case .h264: 
                return .h264
            case .proRes:
                #if !os(visionOS)
                return .proRes4444
                #else
                print("AsyncGraphics - Warning: ProRes not supported on visionOS. Falling back to HEVC.")
                return .hevc
                #endif
            case .hevc:
                return .hevc
            }
        }
    }
    private let codec: VideoCodec
    
    public enum VideoFormat: String, CaseIterable, Sendable {
        case mov
        case mp4
        public var type: AVFileType {
            switch self {
            case .mov: return .mov
            case .mp4: return .mp4
            }
        }
    }
    private let format: VideoFormat
    
    private let resolution: CGSize
    
    private var frameIndex: Int = 0
    
    public private(set) var recording: Bool = false
    private var appending: Bool = false
    private var stopping: Bool = false
    
    enum RecordError: AGLocalizedError {
        
        case alreadyStarted
        case startNotCalled
        case noFramesRecorded
        case mismatchResolution
        case isNotReadyForMoreMediaData
        case badWriterState(Int, String?)
        case writerFailed
        case appendFailed
        case currentlyAppending
        case noFrameRateProvided

        func errorResource(in locale: Locale) -> LocalizedStringResource {
            switch self {
            case .alreadyStarted: return .ag("error.record.alreadyStarted", locale: locale)
            case .startNotCalled: return .ag("error.record.startNotCalled", locale: locale)
            case .noFramesRecorded: return .ag("error.record.noFramesRecorded", locale: locale)
            case .mismatchResolution: return .ag("error.record.mismatchResolution", locale: locale)
            case .isNotReadyForMoreMediaData: return .ag("error.record.isNotReadyForMoreMediaData", locale: locale)
            case .badWriterState(let status, let error):
                let detail: String = error.map { "\n\n" + $0 } ?? ""
                return LocalizedStringResource(
                    "error.record.badWriterState", defaultValue: "The video writer is in an invalid state (\(status)).\(detail)",
                    locale: locale, bundle: .atURL(Bundle.module.bundleURL)
                )
            case .writerFailed: return .ag("error.record.writerFailed", locale: locale)
            case .appendFailed: return .ag("error.record.appendFailed", locale: locale)
            case .currentlyAppending: return .ag("error.record.currentlyAppending", locale: locale)
            case .noFrameRateProvided: return .ag("error.record.noFrameRateProvided", locale: locale)
            }
        }
    }

    public init(fps: Double? = 30.0, kbps: Int = 10_000, format: VideoFormat = .mov, codec: VideoCodec = .hevc, resolution: CGSize) {
        self.fps = fps
        self.kbps = kbps
        self.format = format
        self.resolution = resolution
        self.codec = codec
    }
    
    public func start() throws {
        
        guard !recording, av == nil else {
            throw RecordError.alreadyStarted
        }
        
        // A ProRes track has one color profile. Its first frame determines that profile.
        if codec != .proRes {
            av = try makeWriter(hdr: false)
        }
        recording = true
    }

    private func makeWriter(hdr: Bool) throws -> AV {
        let id = UUID().uuidString.split(separator: "-").first!
        let name: String = "AsyncGraphics_\(id).\(format.rawValue)"
        
        let folderURL: URL = FileManager.default.temporaryDirectory.appendingPathComponent("AsyncGraphics")
        
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        
        let url = folderURL.appendingPathComponent("\(name)")
        
        let writer = try AVAssetWriter(outputURL: url, fileType: format.type)
    
        var settings: [String: Any] = [
            AVVideoCodecKey: codec.type,
            AVVideoWidthKey: resolution.width,
            AVVideoHeightKey: resolution.height,
        ]
        if codec != .proRes {
            let bps: Int = kbps * 1_000
            settings[AVVideoCompressionPropertiesKey] = [AVVideoAverageBitRateKey: bps]
        }
        if hdr {
            settings[AVVideoColorPropertiesKey] = Self.hdrColorProperties
        }
        guard writer.canApply(outputSettings: settings, forMediaType: .video) else {
            throw RecordError.writerFailed
        }
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
        input.expectsMediaDataInRealTime = true
        
        guard writer.canAdd(input) else { throw RecordError.writerFailed }
        writer.add(input)
        
        var attributes: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: hdr ? kCVPixelFormatType_64RGBAHalf : kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: resolution.width,
            kCVPixelBufferHeightKey as String: resolution.height
        ]
        if hdr {
            attributes[kCVPixelBufferMetalCompatibilityKey as String] = true
            attributes[kCVPixelBufferIOSurfacePropertiesKey as String] = [:] as [String: Any]
        }
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: attributes)
        guard writer.startWriting() else { throw writer.error ?? RecordError.writerFailed }
        writer.startSession(atSourceTime: .zero)
        return AV(writer: writer, input: input, adaptor: adaptor, url: url, hdr: hdr)
    }

    public func append(graphic: Graphic) async throws {
        guard let fps else {
            throw RecordError.noFrameRateProvided
        }
        let time: CMTime = CMTimeMake(value: Int64(frameIndex * 1_000), timescale: Int32(fps * 1_000))
        try await append(graphic: graphic, at: time)
    }
    
    public func append(graphic: Graphic, at time: TimeInterval) async throws {
        let time: CMTime = CMTimeMake(value: Int64(time * 1_000), timescale: Int32(1_000))
        try await append(graphic: graphic, at: time)
    }
    
    public func append(graphic: Graphic, at time: CMTime) async throws {
        
        if stopping { return }
        if !recording { return }
        
        if appending {
            throw RecordError.currentlyAppending
        }
        
        appending = true
        defer {
            appending = false
        }
        
        guard graphic.resolution == resolution else {
            throw RecordError.mismatchResolution
        }
        if av == nil {
            #if os(visionOS)
            av = try makeWriter(hdr: false)
            #else
            let highPrecision: Bool = graphic.bits == ._16 || graphic.bits == ._32
            av = try makeWriter(hdr: codec.type == .proRes4444 && highPrecision)
            #endif
        }
        guard let av else { throw RecordError.startNotCalled }
        guard av.writer.status == .writing else {
            throw RecordError.badWriterState(av.writer.status.rawValue, av.writer.error?.localizedDescription)
        }

        let pixelBuffer: CVPixelBuffer
        if av.hdr {
            pixelBuffer = try Self.hdrPixelBuffer(for: graphic, adaptor: av.adaptor)
        } else {
            let bgra: Graphic = try await graphic.withBits(.bit8).channelMix(red: .blue, blue: .red)
            pixelBuffer = try TextureMap.pixelBuffer(texture: bgra.texture)
        }

        while !av.input.isReadyForMoreMediaData {
            guard recording, !stopping, self.av?.writer === av.writer else { throw CancellationError() }
            guard av.writer.status == .writing else {
                throw RecordError.badWriterState(av.writer.status.rawValue, av.writer.error?.localizedDescription)
            }
            try await Task.sleep(for: .milliseconds(2))
        }
        try Task.checkCancellation()
        guard recording, !stopping, self.av?.writer === av.writer else { throw CancellationError() }
        guard av.adaptor.append(pixelBuffer, withPresentationTime: time) else {
            throw RecordError.appendFailed
        }
        
        frameIndex += 1
    }
 
    public func stop() async throws -> Data {
        
        let url: URL = try await stop()
        
        let data = try Data(contentsOf: url)
        
        try FileManager.default.removeItem(at: url)
        
        return data
    }
    
    public func stop() async throws -> URL {
        
        stopping = true
        
        defer {
            cleanup()
            stopping = false
        }
        
        guard let av else {
            throw recording ? RecordError.noFramesRecorded : RecordError.startNotCalled
        }
        
        guard frameIndex > 0 else {
            throw RecordError.noFramesRecorded
        }
        
        guard av.writer.status != .failed else {
            throw RecordError.writerFailed
        }

        av.input.markAsFinished()
        
        await withCheckedContinuation { continuation in
        
            av.writer.finishWriting {
            
                continuation.resume()
            }
        }
        
        guard av.writer.status == .completed else {
            throw RecordError.badWriterState(av.writer.status.rawValue, av.writer.error?.localizedDescription)
        }
        return av.url
    }
    
    public func cancel() {
        if av?.writer.status == .writing {
            av?.writer.cancelWriting()
        }
        cleanup()
    }
    
    private func cleanup() {
        frameIndex = 0
        av = nil
        recording = false
    }
}
