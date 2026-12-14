import CoreGraphics

actor WarpMeshCache {

    enum Geometry: Equatable, Sendable {
        case cornerPin(topLeft: CGPoint, topRight: CGPoint, bottomLeft: CGPoint, bottomRight: CGPoint,
                       perspective: Bool, subdivisions: Int, inverse: Bool = false)
        case grid(Graphic.Grid, perspective: Bool, subdivisions: Int?)

        func makeVertexBuffer() throws -> Renderer.VertexBuffer {
            switch self {
            case let .cornerPin(topLeft, topRight, bottomLeft, bottomRight, perspective, subdivisions, inverse):
                let grid: [[Renderer.Vertex]] = Graphic.cornerPinVertices(
                    topLeft: topLeft, topRight: topRight, bottomLeft: bottomLeft, bottomRight: bottomRight,
                    perspective: perspective, subdivisions: subdivisions, inverse: inverse
                )
                return try Renderer.VertexBuffer(vertices: Graphic.mapVertices(grid, subdivisions: subdivisions))
            case let .grid(grid, perspective, subdivisions):
                let vertices: [Renderer.Vertex] = grid.flatVertices(
                    perspective: perspective,
                    subdivisions: subdivisions
                )
                return try Renderer.VertexBuffer(vertices: vertices)
            }
        }

        var fitsCache: Bool {
            switch self {
            case .cornerPin(_, _, _, _, _, let subdivisions, _):
                return Self.maximumCellCount(subdivisions: subdivisions) >= 1
            case .grid(let grid, _, let subdivisions):
                var remainingCells: Int = Self.maximumCellCount(subdivisions: subdivisions)
                // The key retains the arrays' backing storage, including unused capacity.
                var remainingElements: Int = WarpMeshCache.maximumGridElements - grid.vertices.capacity
                guard remainingCells > 0, remainingElements >= 0 else { return false }
                var previousWidth: Int = 0
                for row in grid.vertices {
                    guard row.capacity <= remainingElements else { return false }
                    remainingElements -= row.capacity
                    remainingCells -= max(0, min(previousWidth, row.count) - 1)
                    guard remainingCells >= 0 else { return false }
                    previousWidth = row.count
                }
                return true
            }
        }

        private static func maximumCellCount(subdivisions: Int?) -> Int {
            let vertexLimit: Int = WarpMeshCache.maximumVertexBufferLength / MemoryLayout<SIMD4<Float>>.stride
            guard let subdivisions else { return vertexLimit / 12 } // Four triangles around the cell center.
            guard subdivisions > 0 else { return 0 }
            return vertexLimit / 6 / subdivisions / subdivisions
        }
    }

    static let shared = WarpMeshCache()

    // Bound both GPU buffers and the control grids retained for equality checks.
    private static let maximumEntryCount: Int = 8
    private static let maximumVertexBufferLength: Int = 1536 * 1024
    private static let maximumGridElements: Int = 4096
    private var entries: [(geometry: Geometry, vertexBuffer: Renderer.VertexBuffer)] = []

    nonisolated func vertexBuffer(for geometry: Geometry) async throws -> Renderer.VertexBuffer {
        guard geometry.fitsCache,
              await Renderer.optimization.contains(.cacheWarpVertexBuffers) else {
            return try geometry.makeVertexBuffer()
        }
        return try await cachedVertexBuffer(for: geometry)
    }

    private func cachedVertexBuffer(for geometry: Geometry) throws -> Renderer.VertexBuffer {
        if let index: Int = entries.lastIndex(where: { $0.geometry == geometry }) {
            let entry: (geometry: Geometry, vertexBuffer: Renderer.VertexBuffer) = entries[index]
            if index != entries.count - 1 {
                entries.remove(at: index)
                entries.append(entry)
            }
            return entry.vertexBuffer
        }
        let vertexBuffer: Renderer.VertexBuffer = try geometry.makeVertexBuffer()
        if entries.count == Self.maximumEntryCount {
            entries.removeFirst()
        }
        entries.append((geometry, vertexBuffer))
        return vertexBuffer
    }
}
