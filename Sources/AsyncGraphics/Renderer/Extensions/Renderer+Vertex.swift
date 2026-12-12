//
//  Created by Anton Heestand on 2022-04-21.
//

@preconcurrency import Metal
import CoreGraphics

protocol Vertexable {
    var buffer: [Float] { get }
}

extension Renderer {
    
    struct Vertex: Vertexable {
        
        let x, y: CGFloat
        let u, v: CGFloat
        
        var buffer: [Float] {
            [x, y, u, v].map(Float.init)
        }
    }
    
    struct Vertex3D: Vertexable {
        
        let x, y, z: CGFloat
        let u, v, w: CGFloat
        
        var buffer: [Float] {
            [x, y, z, u, v, w].map(Float.init)
        }
    }
    
    struct VertexBuffer: Sendable {
        let buffer: MTLBuffer
        let count: Int

        init(vertices: [Vertex]) throws {
            precondition(!vertices.isEmpty)
            let packed: [SIMD4<Float>] = vertices.map { vertex in
                SIMD4(Float(vertex.x), Float(vertex.y), Float(vertex.u), Float(vertex.v))
            }
            let length: Int = packed.count * MemoryLayout<SIMD4<Float>>.stride
            guard let buffer: MTLBuffer = metalDevice.makeBuffer(bytes: packed, length: length) else {
                throw RendererError.failedToMakeVertexQuadBuffer
            }
            self.buffer = buffer
            self.count = packed.count
        }
    }

    enum Vertices {
        
        case indirect(count: Int, type: MTLPrimitiveType)
        case direct([any Vertexable], type: MTLPrimitiveType)
        case buffer(VertexBuffer, type: MTLPrimitiveType)
        
        var type: MTLPrimitiveType {
            switch self {
            case .indirect(_, let type), .direct(_, let type), .buffer(_, let type):
                return type
            }
        }
        
        var count: Int {
            switch self {
            case .indirect(let count, _):
                return count
            case .direct(let vertices, _):
                return vertices.count
            case .buffer(let vertexBuffer, _):
                return vertexBuffer.count
            }
        }
    }

    static func makeVertexQuadBuffer() throws -> MTLBuffer {
        let a = Vertex(x: -1.0, y: -1.0, u: 0.0, v: 1.0)
        let b = Vertex(x: 1.0, y: -1.0, u: 1.0, v: 1.0)
        let c = Vertex(x: -1.0, y: 1.0, u: 0.0, v: 0.0)
        let d = Vertex(x: 1.0, y: 1.0, u: 1.0, v: 0.0)
        let vertices: [Vertex] = [a, b, c, b, c, d]
        return try buffer(vertices: vertices)
    }
    
    static func buffer(vertices: [any Vertexable]) throws -> MTLBuffer {
        precondition(!vertices.isEmpty)
        let floats: [Float] = vertices.flatMap(\.buffer)
        return try buffer(floats: floats)
    }
    
    private static func buffer(floats: [Float]) throws -> MTLBuffer {
        precondition(!floats.isEmpty)
        let dataSize = floats.count * MemoryLayout.size(ofValue: floats[0])
        guard let buffer = metalDevice.makeBuffer(bytes: floats, length: dataSize, options: []) else {
            throw RendererError.failedToMakeVertexQuadBuffer
        }
        return buffer
    }
}
