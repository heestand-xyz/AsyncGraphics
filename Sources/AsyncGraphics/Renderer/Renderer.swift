//
//  Renderer.swift
//  LiveGraphics
//
//  Created by Anton Heestand on 2021-09-18.
//

import Foundation
import SwiftUI
@preconcurrency import Metal
import MetalKit
import TextureMap
import Spatial

@globalActor
public actor RenderActor {
    public static let shared = RenderActor()
    @discardableResult
    public static func run<T: Sendable>(_ operation: @escaping @RenderActor () async throws -> T) async rethrows -> T {
        try await operation()
    }
}

public struct Renderer {
    
    /// *Experimental* performance optimisations.
    @available(*, unavailable, renamed: "optimization")
    @RenderActor
    public static var optimizationMode: Bool = true
    
    public struct Optimization: OptionSet, Hashable, Sendable {
        
        public let rawValue: Int
        
        /// Remove this option if you run a lot of parallel renders.
        public static let cacheCommandQueue = Optimization(rawValue: 1 << 0)
        public static let cacheQuadVertexBuffer = Optimization(rawValue: 1 << 1)
        public static let cachePipelineState = Optimization(rawValue: 1 << 2)
        public static let cacheSampler = Optimization(rawValue: 1 << 3)
        /// Reuse vertex buffers for Corner Pin and Grid Warp when their geometry is stable.
        public static let cacheWarpVertexBuffers = Optimization(rawValue: 1 << 4)
        
        public static var all: Optimization {
            [
                .cacheCommandQueue,
                .cacheQuadVertexBuffer,
                .cachePipelineState,
                .cacheSampler,
                .cacheWarpVertexBuffers,
            ]
        }
        
        public init(rawValue: Int) {
            self.rawValue = rawValue
        }
    }
    
    /// By default all optimizations are enabled.
    @RenderActor
    public static var optimization: Optimization = .all
    
    /// Recycle an old graphic.
    ///
    /// Please don't use the graphic after setting it here, as it will be overwritten on next render with the same resolution and bits.
    @RenderActor
    public static var recycleGraphic: Graphic?
    
    /// Hardcoded. Defined as ARRMAX in shaders.
    private static let uniformArrayMaxLimit: Int = 128
    
    public static let metalDevice: MTLDevice = {
        guard let device = MTLCreateSystemDefaultDevice() else {
            fatalError("Device Not Supported")
        }
        return device
    }()
    
    @RenderActor
    public static var customMetalLibrary: MTLLibrary?
    
    @RenderActor
    public static var defaultMetalLibrary: MTLLibrary? = {
        do {
            return try metalDevice.makeDefaultLibrary(bundle: .module)
        } catch {
            print("AsyncGraphics - Default metal library not found. Please provide a metal library with: `Renderer.customMetalLibrary = ...`. Error:", error)
            return nil
        }
    }()
    
    /// This is the `customMetalLibrary` if available, otherwise it is the `defaultMetalLibrary`.
    @RenderActor
    public static var metalLibrary: MTLLibrary? {
        customMetalLibrary ?? defaultMetalLibrary
    }
    
    @RenderActor
    static var storedRenderPipelines: [PipelineProxy: MTLRenderPipelineState] = [:]
    @RenderActor
    static var storedComputePipelines: [Pipeline3DProxy: MTLComputePipelineState] = [:]
    static let storedVertexQuadBuffer: MTLBuffer? = try? makeVertexQuadBuffer()
    
    actor CommandQueueActor {
        
        private struct Pack: Sendable {
            let id: UUID
            let commandQueue: MTLCommandQueue
            static let maxUseCount: Int = 64
            var useCount: Int = 0
        }
        
        private var packs: [Pack] = []
        
        func use() -> (UUID, MTLCommandQueue)? {
            if packs.isEmpty || !packs.contains(where: { $0.useCount < Pack.maxUseCount }) {
                guard let commandQueue: MTLCommandQueue = metalDevice.makeCommandQueue() else { return nil }
                let pack = Pack(id: UUID(), commandQueue: commandQueue)
                packs.append(pack)
            }
            guard let packIndex: Int = packs.firstIndex(where: { $0.useCount < Pack.maxUseCount }) else { return nil }
            packs[packIndex].useCount += 1
            let packID: UUID = packs[packIndex].id
            let commandQueue: MTLCommandQueue = packs[packIndex].commandQueue
            return (packID, commandQueue)
        }
        
        func used(id: UUID) {
            guard let packIndex: Int = packs.firstIndex(where: { $0.id == id }),
                  packs[packIndex].useCount > 0 else { return }
            packs[packIndex].useCount -= 1
            // Keep one idle queue for the next render, without retaining overflow queues.
            if packs[packIndex].useCount == 0,
               packs.contains(where: { $0.id != id && $0.useCount == 0 }) {
                packs.remove(at: packIndex)
            }
        }
    }
    static let commandQueueActor = CommandQueueActor()
    
    public static func useCommandQueue() async -> (UUID?, MTLCommandQueue?) {
        let optimization = await optimization
        return await useCommandQueue(optimization: optimization)
    }

    static func useCommandQueue(optimization: Optimization) async -> (UUID?, MTLCommandQueue?) {
        if optimization.contains(.cacheCommandQueue) {
            guard let (id, commandQueue) = await commandQueueActor.use() else { return (nil, nil) }
            return (id, commandQueue)
        } else {
            return (nil, metalDevice.makeCommandQueue())
        }
    }
    
    public static func usedCommandQueue(id: UUID) async {
        await commandQueueActor.used(id: id)
    }
    
    /// Basic
    static func render<U: Uniforms, G: Graphicable>(
        name: String,
        shader: Shader,
        graphics: [Graphicable] = [],
        uniforms: U = EmptyUniforms(),
        metadata: Metadata? = nil,
        options: Options = Options()
    ) async throws -> G {
        
        try await render(
            name: name,
            shader: shader,
            graphics: graphics,
            uniforms: uniforms,
            arrayUniforms: [],
            emptyArrayUniform: EmptyUniforms(),
            vertexUniforms: EmptyUniforms(),
            metadata: metadata,
            options: options
        )
    }
    
    /// Array
    static func render<U: Uniforms, AU: Uniforms, G: Graphicable>(
        name: String,
        shader: Shader,
        graphics: [Graphicable] = [],
        uniforms: U = EmptyUniforms(),
        arrayUniforms: [AU],
        emptyArrayUniform: AU? = nil,
        metadata: Metadata? = nil,
        options: Options = Options()
    ) async throws -> G {
        
        try await render(
            name: name,
            shader: shader,
            graphics: graphics,
            uniforms: uniforms,
            arrayUniforms: arrayUniforms,
            emptyArrayUniform: emptyArrayUniform,
            vertexUniforms: EmptyUniforms(),
            metadata: metadata,
            options: options
        )
    }
    
    /// Camera
    static func render<U: Uniforms>(
        name: String,
        shader: Shader,
        graphics: [Graphicable] = [],
        uniforms: U = EmptyUniforms(),
        vertices: Vertices,
        camera: Camera,
        rotationX: Angle = .zero,
        rotationY: Angle = .zero,
        rotationZ: Angle = .zero,
        metadata: Metadata? = nil,
        options: Options = Options()
    ) async throws -> Graphic {
        
        guard options.depth else {
            fatalError("Depth Option Must be True for Camera")
        }
        
        guard let resolution: CGSize = metadata?.resolution as? CGSize else {
            fatalError("2D Resolution Needed for Camera Rendering")
        }
        
        let projectionMatrix: matrix_float4x4 = perspective(
            fovyRadians: radians(degrees: Float(camera.fieldOfView.degrees)),
            aspectRatio: Float(resolution.aspectRatio),
            nearZ: Float(camera.near),
            farZ: Float(camera.far))
        
        let position: matrix_float4x4 = translation(Float(camera.position.x),
                                                    Float(camera.position.y),
                                                    Float(camera.position.z))
        let rotationX: matrix_float4x4 = rotation(radians: Float(rotationX.radians),
                                                  axis: SIMD3<Float>(1, 0, 0))
        let rotationY: matrix_float4x4 = rotation(radians: Float(rotationY.radians),
                                                  axis: SIMD3<Float>(0, 1, 0))
        let rotationZ: matrix_float4x4 = rotation(radians: Float(rotationZ.radians),
                                                  axis: SIMD3<Float>(0, 0, 1))
        let rotation: matrix_float4x4 = simd_mul(simd_mul(rotationX, rotationY), rotationZ)
        let modelViewMatrix: matrix_float4x4 = simd_mul(position, rotation)
        
        let cameraUniforms = CameraUniforms(
            projectionMatrix: projectionMatrix,
            modelViewMatrix: modelViewMatrix)

        return try await render(
            name: name,
            shader: shader,
            graphics: graphics,
            uniforms: uniforms,
            arrayUniforms: [],
            emptyArrayUniform: EmptyUniforms(),
            vertexUniforms: cameraUniforms,
            vertices: vertices,
            metadata: metadata,
            options: options
        )
    }
    
    /// Vertex
    static func render<U: Uniforms, VU: Uniforms, G: Graphicable>(
        name: String,
        shader: Shader,
        graphics: [Graphicable] = [],
        uniforms: U = EmptyUniforms(),
        vertexUniforms: VU = EmptyUniforms(),
        vertices: Vertices,
        metadata: Metadata? = nil,
        options: Options = Options()
    ) async throws -> G {
        
        try await render(
            name: name,
            shader: shader,
            graphics: graphics,
            uniforms: uniforms,
            arrayUniforms: [],
            emptyArrayUniform: EmptyUniforms(),
            vertexUniforms: vertexUniforms,
            vertices: vertices,
            metadata: metadata,
            options: options
        )
    }
    
    /// **Main** with static uniforms buffer
    private static func render<U: Uniforms, AU: Uniforms, VU: Uniforms, G: Graphicable>(
        name: String,
        shader: Shader,
        graphics: [Graphicable] = [],
        uniforms: U,
        arrayUniforms: [AU],
        emptyArrayUniform: AU?,
        vertexUniforms: VU,
        vertices: Vertices? = nil,
        metadata: Metadata? = nil,
        options: Options = Options()
    ) async throws -> G {
        var uniformsBuffer: MTLBuffer?
        if uniforms is EmptyUniforms == false {
            var uniforms: U = uniforms
            let size = MemoryLayout<U>.size
            guard let buffer = metalDevice.makeBuffer(bytes: &uniforms, length: size) else {
                throw RendererError.failedToMakeUniformBuffer
            }
            uniformsBuffer = buffer
        }
        
        var arrayUniformsBuffer: MTLBuffer?
        var activeArrayUniformsBuffer: MTLBuffer?
        if !arrayUniforms.isEmpty {
            
            var bufferUniforms: [AU] = arrayUniforms
            // Fixed-size shader arrays use a padded payload and a parallel active mask.
            // Counted shader buffers read only the supplied elements.
            if let emptyArrayUniform {
                let limit: Int = options.overrideUniformArrayMaxLimit ?? Self.uniformArrayMaxLimit
                let activeCount: Int = min(arrayUniforms.count, limit)
                if activeCount < arrayUniforms.count {
                    bufferUniforms = Array(arrayUniforms.prefix(limit))
                    print("AsyncGraphics - Renderer - Max limit of uniform arrays exceeded. Trailing values will be truncated. \(arrayUniforms.count) / \(limit)")
                } else {
                    bufferUniforms.append(contentsOf: repeatElement(emptyArrayUniform, count: limit - activeCount))
                }
                var active: [Bool] = Array(repeating: true, count: activeCount)
                active.append(contentsOf: repeatElement(false, count: limit - activeCount))
                guard let buffer = metalDevice.makeBuffer(bytes: active, length: MemoryLayout<Bool>.stride * limit) else {
                    throw RendererError.failedToMakeArrayUniformBuffer
                }
                activeArrayUniformsBuffer = buffer
            }
            let size: Int = MemoryLayout<AU>.stride * bufferUniforms.count
            guard let buffer = metalDevice.makeBuffer(bytes: bufferUniforms, length: size) else {
                throw RendererError.failedToMakeArrayUniformBuffer
            }
            arrayUniformsBuffer = buffer
        }
        
        let hasVertices: Bool = vertexUniforms is EmptyUniforms == false
        
        var vertexUniformsBuffer: MTLBuffer?
        if hasVertices {
            var uniforms: VU = vertexUniforms
            let size = MemoryLayout<VU>.size
            guard let buffer = metalDevice.makeBuffer(bytes: &uniforms, length: size) else {
                throw RendererError.failedToMakeVertexUniformBuffer
            }
            vertexUniformsBuffer = buffer
        }
        
        return try await render(
            name: name,
            shader: shader,
            graphics: graphics,
            uniformsBuffer: uniformsBuffer,
            arrayUniformsBuffer: arrayUniformsBuffer,
            activeArrayUniformsBuffer: activeArrayUniformsBuffer,
            vertexUniformsBuffer: vertexUniformsBuffer,
            vertices: vertices,
            metadata: metadata,
            options: options
        )
    }
    
    /// **Main**
    static func render<G: Graphicable>(
        name: String,
        shader: Shader,
        graphics: [Graphicable] = [],
        uniformsBuffer: MTLBuffer? = nil,
        arrayUniformsBuffer: MTLBuffer? = nil,
        activeArrayUniformsBuffer: MTLBuffer? = nil,
        vertexUniformsBuffer: MTLBuffer? = nil,
        vertices: Vertices? = nil,
        metadata: Metadata? = nil,
        options: Options = Options()
    ) async throws -> G {
        
#if DEBUG
        let performanceInterval = AGPerformanceTrace.rendering.begin("Render async", detail: name)
        defer { AGPerformanceTrace.rendering.end(performanceInterval) }
        var preparationInterval = AGPerformanceTrace.rendering.begin("Prepare and encode async", detail: name)
        defer { AGPerformanceTrace.rendering.end(preparationInterval) }
#endif
        let resolvedMetadata = try resolveMetadata(metadata, graphics: graphics)
        let resolution = resolvedMetadata.resolution
        let colorSpace = resolvedMetadata.colorSpace
        let bits = resolvedMetadata.bits
        
        let arrayTexture: MTLTexture? = options.isArray ? try await graphics.map(\.texture).texture(type: .typeArray) : nil
        let sampleCount: Int = options.sampleCount
        let is3D: Bool = resolution is Size3D
        let resources = try await prepareRenderResources(
            shader: shader,
            bits: bits,
            sampleCount: sampleCount,
            is3D: is3D,
            recycleResolution: resolution as? CGSize,
            hasGraphics: !graphics.isEmpty,
            options: options
        )
        let (targetTexture, depthTexture) = try prepareRenderTextures(
            resolution: resolution,
            bits: bits,
            sampleCount: sampleCount,
            graphics: graphics,
            recycledTexture: resources.recycledTexture,
            options: options
        )
        
        let (commandQueueID, commandQueue): (UUID?, MTLCommandQueue?) = await useCommandQueue(optimization: resources.optimization)
        guard let commandQueue else {
            throw RendererError.failedToMakeCommandQueue
        }
        var graphic: G
        do {
            guard let commandBuffer: MTLCommandBuffer = commandQueue.makeCommandBuffer() else {
                throw RendererError.failedToMakeCommandBuffer
            }
        
            let commandEncoder: MTLCommandEncoder
            if !is3D {
                let renderCommandEncoder: MTLRenderCommandEncoder = try self.commandEncoder(
                    texture: targetTexture,
                    secondaryColorTexture: options.secondaryColorTexture,
                    depthTexture: depthTexture,
                    clearColor: options.clearColor,
                    commandBuffer: commandBuffer)
                commandEncoder = renderCommandEncoder
            } else {
                guard let computeCommandEncoder: MTLComputeCommandEncoder = commandBuffer.makeComputeCommandEncoder() else {
                    throw RendererError.failedToMakeComputeCommandEncoder
                }
                commandEncoder = computeCommandEncoder
            }
            do {
        
                configurePipeline(
                    commandEncoder: commandEncoder,
                    pipeline: resources.pipeline,
                    options: options
                )
                bindTexturesAndSampler(
                    commandEncoder: commandEncoder,
                    targetTexture: targetTexture,
                    arrayTexture: arrayTexture,
                    graphics: graphics,
                    shader: shader,
                    sampler: resources.sampler
                )
                bindUniformBuffers(
                    commandEncoder: commandEncoder,
                    uniformsBuffer: uniformsBuffer,
                    arrayUniformsBuffer: arrayUniformsBuffer,
                    activeArrayUniformsBuffer: activeArrayUniformsBuffer,
                    vertexUniformsBuffer: vertexUniformsBuffer
                )
                try encodeDraw(
                    commandEncoder: commandEncoder,
                    vertices: vertices,
                    resolution: resolution,
                    optimization: resources.optimization
                )
                commandEncoder.endEncoding()
            
            } catch {
                commandEncoder.endEncoding()
                throw error
            }
        
            try Task.checkCancellation()
        
#if DEBUG
            AGPerformanceTrace.rendering.end(preparationInterval)
            preparationInterval = nil
#endif
            // MARK: Render
            graphic = try await submitAndWait(
                commandBuffer: commandBuffer,
                name: name,
                targetTexture: targetTexture,
                bits: bits,
                colorSpace: colorSpace
            )
        } catch {
            // Encoding failures and pre-commit cancellation must return the lease too.
            if let commandQueueID {
                await usedCommandQueue(id: commandQueueID)
            }
            throw error
        }
        // submitAndWait returns only after the GPU has finished this buffer.
        if let commandQueueID {
            await usedCommandQueue(id: commandQueueID)
        }
        if sampleCount > 1 {
            
            let graphic2d = graphic as! Graphic
            graphic = try await graphic2d.downSample() as! G
        }
        try Task.checkCancellation()
        
        return graphic
    }
    
    private static func resolveMetadata(
        _ metadata: Metadata?,
        graphics: [Graphicable]
    ) throws -> Metadata {
        guard let resolution: MultiDimensionalResolution = metadata?.resolution ?? {
            if let graphic = graphics.first as? Graphic {
                return graphic.resolution
            } else if let graphic3d = graphics.first as? Graphic3D {
                return graphic3d.resolution
            }
            return nil
        }(),
        let colorSpace: TMColorSpace = metadata?.colorSpace ?? graphics.first?.colorSpace,
        let bits: TMBits = metadata?.bits ?? graphics.first?.bits else {
            throw RendererError.badMetadata
        }

        return Metadata(resolution: resolution, colorSpace: colorSpace, bits: bits)
    }

    private static func prepareRenderTextures(
        resolution: MultiDimensionalResolution,
        bits: TMBits,
        sampleCount: Int,
        graphics: [Graphicable],
        recycledTexture: MTLTexture?,
        options: Options
    ) throws -> (MTLTexture, MTLTexture?) {
        func makeTargetTexture() throws -> MTLTexture {
            if let resolution: CGSize = resolution as? CGSize {
                return try .empty(
                    resolution: resolution,
                    bits: bits,
                    sampleCount: sampleCount)
            } else if let resolution: Size3D = resolution as? Size3D {
                return try .empty3d(
                    resolution: resolution,
                    bits: bits,
                    usage: .write)
            }
            fatalError("Unknown Graphicable")
        }

        let targetTexture: MTLTexture
        if options.targetSourceTexture {
            guard let texture: MTLTexture = graphics.first?.texture else {
                throw RendererError.noTargetTextureFound
            }
            if texture.usage.contains(.renderTarget) {
                targetTexture = texture
            } else {
                print("AsyncGraphics - Renderer - Warning: Target source texture's render target usage not present. Falling back to new texture.")
                targetTexture = try makeTargetTexture()
            }
        } else if let recycledTexture {
            targetTexture = recycledTexture
        } else {
            targetTexture = try makeTargetTexture()
        }
        var depthTexture: MTLTexture?
        if options.depth, let size = resolution as? CGSize {

            let depthTextureDescriptor = MTLTextureDescriptor.texture2DDescriptor(
                pixelFormat: options.stencil ? .depth32Float_stencil8 : .depth32Float,
                width: Int(size.width),
                height: Int(size.height),
                mipmapped: false)

            depthTextureDescriptor.usage = [.renderTarget, .shaderRead]

            depthTexture = metalDevice.makeTexture(descriptor: depthTextureDescriptor)
        }

        return (targetTexture, depthTexture)
    }

    private static func configurePipeline(
        commandEncoder: MTLCommandEncoder,
        pipeline: PreparedPipeline,
        options: Options
    ) {
        // MARK: Pipeline

        if let renderCommandEncoder = commandEncoder as? MTLRenderCommandEncoder {
            guard case .render(let pipeline) = pipeline else {
                preconditionFailure("A render encoder requires a render pipeline.")
            }
            renderCommandEncoder.setRenderPipelineState(pipeline)
            if options.depth {

                let depthStateDescriptor = MTLDepthStencilDescriptor()
                depthStateDescriptor.depthCompareFunction = .less
                depthStateDescriptor.isDepthWriteEnabled = true

                let depthState: MTLDepthStencilState = metalDevice.makeDepthStencilState(descriptor: depthStateDescriptor)!

                renderCommandEncoder.setDepthStencilState(depthState)
            }

        } else if let computeCommandEncoder = commandEncoder as? MTLComputeCommandEncoder {
            guard case .compute(let pipeline) = pipeline else {
                preconditionFailure("A compute encoder requires a compute pipeline.")
            }
            computeCommandEncoder.setComputePipelineState(pipeline)
        }
    }

    private static func bindTexturesAndSampler(
        commandEncoder: MTLCommandEncoder,
        targetTexture: MTLTexture,
        arrayTexture: MTLTexture?,
        graphics: [Graphicable],
        shader: Shader,
        sampler: MTLSamplerState?
    ) {
        if let computeCommandEncoder = commandEncoder as? MTLComputeCommandEncoder {
            computeCommandEncoder.setTexture(targetTexture, index: 0)
        }
        if !graphics.isEmpty {
            if let arrayTexture: MTLTexture = arrayTexture {

                if let renderCommandEncoder = commandEncoder as? MTLRenderCommandEncoder {

                    renderCommandEncoder.setFragmentTexture(arrayTexture, index: 0)

                } else if let computeCommandEncoder = commandEncoder as? MTLComputeCommandEncoder {

                    computeCommandEncoder.setTexture(arrayTexture, index: 1)
                }

            } else {

                for (index, graphic) in graphics.enumerated() {

                    if let renderCommandEncoder = commandEncoder as? MTLRenderCommandEncoder {

                        if case .custom = shader {
                            renderCommandEncoder.setVertexTexture(graphic.texture, index: index)
                        } else {
                            renderCommandEncoder.setFragmentTexture(graphic.texture, index: index)
                        }

                    } else if let computeCommandEncoder = commandEncoder as? MTLComputeCommandEncoder {

                        computeCommandEncoder.setTexture(graphic.texture, index: index + 1)
                    }
                }
            }
            // MARK: Sampler

            guard let sampler else {
                preconditionFailure("Source textures require a prepared sampler.")
            }

            if let renderCommandEncoder = commandEncoder as? MTLRenderCommandEncoder {

                if case .custom = shader {
                    renderCommandEncoder.setVertexSamplerState(sampler, index: 0)
                } else {
                    renderCommandEncoder.setFragmentSamplerState(sampler, index: 0)
                }

            } else if let computeCommandEncoder = commandEncoder as? MTLComputeCommandEncoder {

                computeCommandEncoder.setSamplerState(sampler, index: 0)
            }
        }
    }

    private static func bindUniformBuffers(
        commandEncoder: MTLCommandEncoder,
        uniformsBuffer: MTLBuffer?,
        arrayUniformsBuffer: MTLBuffer?,
        activeArrayUniformsBuffer: MTLBuffer?,
        vertexUniformsBuffer: MTLBuffer?
    ) {
        // MARK: Uniforms

        if let uniformsBuffer {

            if let renderCommandEncoder = commandEncoder as? MTLRenderCommandEncoder {

                renderCommandEncoder.setFragmentBuffer(uniformsBuffer, offset: 0, index: 0)

            } else if let computeCommandEncoder = commandEncoder as? MTLComputeCommandEncoder {

                computeCommandEncoder.setBuffer(uniformsBuffer, offset: 0, index: 0)
            }
        }
        // MARK: Array Uniforms

        if let arrayUniformsBuffer {

            if let renderCommandEncoder = commandEncoder as? MTLRenderCommandEncoder {

                renderCommandEncoder.setFragmentBuffer(arrayUniformsBuffer, offset: 0, index: 1)
                renderCommandEncoder.setFragmentBuffer(activeArrayUniformsBuffer, offset: 0, index: 2)

            } else if let computeCommandEncoder = commandEncoder as? MTLComputeCommandEncoder {

                computeCommandEncoder.setBuffer(arrayUniformsBuffer, offset: 0, index: 1)
                computeCommandEncoder.setBuffer(activeArrayUniformsBuffer, offset: 0, index: 2)
            }
        }
        // MARK: Vertex Uniforms

        if let vertexUniformsBuffer {

            if let renderCommandEncoder = commandEncoder as? MTLRenderCommandEncoder {

                renderCommandEncoder.setVertexBuffer(vertexUniformsBuffer, offset: 0, index: 1)
            }
        }
    }

    private static func encodeDraw(
        commandEncoder: MTLCommandEncoder,
        vertices: Vertices?,
        resolution: MultiDimensionalResolution,
        optimization: Optimization
    ) throws {
        // MARK: Vertex

        if let renderCommandEncoder = commandEncoder as? MTLRenderCommandEncoder {

            switch vertices {
            case .direct(let vertices, _):
                renderCommandEncoder.setVertexBuffer(try buffer(vertices: vertices), offset: 0, index: 0)
            case .buffer(let vertexBuffer, _):
                renderCommandEncoder.setVertexBuffer(vertexBuffer.buffer, offset: 0, index: 0)
            case .indirect:
                // Particle vertex shaders derive their input from vertex_id and textures.
                break
            case nil:
                let vertexBuffer: MTLBuffer
                if optimization.contains(.cacheQuadVertexBuffer), let buffer = storedVertexQuadBuffer {
                    vertexBuffer = buffer
                } else {
                    vertexBuffer = try makeVertexQuadBuffer()
                }
                renderCommandEncoder.setVertexBuffer(vertexBuffer, offset: 0, index: 0)
            }

            renderCommandEncoder.drawPrimitives(type: vertices?.type ?? .triangle,
                                                vertexStart: 0,
                                                vertexCount: vertices?.count ?? 6,
                                                instanceCount: 1)

        } else if let computeCommandEncoder = commandEncoder as? MTLComputeCommandEncoder {

            guard let resolution: Size3D = resolution as? Size3D else {
                fatalError("Non 3D Compute Encoding Not Supported")
            }

            let threadsPerThreadgroup = MTLSize(width: 8, height: 8, depth: 8)
            let threadgroups = MTLSize(
                width: (Int(resolution.width) + threadsPerThreadgroup.width - 1) / threadsPerThreadgroup.width,
                height: (Int(resolution.height) + threadsPerThreadgroup.height - 1) / threadsPerThreadgroup.height,
                depth: (Int(resolution.depth) + threadsPerThreadgroup.depth - 1) / threadsPerThreadgroup.depth
            )
            computeCommandEncoder.dispatchThreadgroups(threadgroups, threadsPerThreadgroup: threadsPerThreadgroup)
        }
    }

    private static func submitAndWait<G: Graphicable>(
        commandBuffer: MTLCommandBuffer,
        name: String,
        targetTexture: MTLTexture,
        bits: TMBits,
        colorSpace: TMColorSpace
    ) async throws -> G {
        return try await withCheckedThrowingContinuation { continuation in
            commandBuffer.addCompletedHandler { completedBuffer in
                if let error = completedBuffer.error {
                    continuation.resume(throwing: error)
                    return
                }
                let graphic = G(id: UUID(),
                                name: name,
                                texture: targetTexture,
                                bits: bits,
                                colorSpace: colorSpace)

                continuation.resume(returning: graphic)
            }

#if DEBUG
            AGPerformanceTrace.rendering.trackGPU(commandBuffer, detail: "\(name) \(targetTexture.width)x\(targetTexture.height)x\(targetTexture.depth)")
#endif
            commandBuffer.commit()
        }
    }
}
