import AsyncGraphics
import PixelColor
import Spatial
import Testing

struct LumaRainbowBlur3DTests {
    @Test
    func zoomSamplesTheImpulseInAnotherDepthSlice() async throws {
        let source = try makeSource()
        let modifier = try await Graphic3D.color(.white, resolution: source.resolution, options: .bit32)
        let zoom = try await source.lumaRainbowBlurredZoom(
            with: modifier,
            radius: 2.5,
            position: Point3D(x: 3.5, y: 2.5, z: 0.5),
            light: 0.5,
            sampleCount: 1,
            placement: .fill,
            options: .edgeStretch
        )
        let circle = try await source.lumaRainbowBlurredCircle(
            with: modifier, radius: 2.5, light: 0.5, sampleCount: 1, placement: .fill, options: .edgeStretch
        )

        // Zoom takes three samples at the center voxel: black in z=1, black in
        // z=2, and the white impulse in z=3, which receives the red endpoint weight.
        // Circle samples within z=2, so neither it nor the original center is red.
        let zoomCenter = try await zoom.voxelColors[2][2][3]
        let circleCenter = try await circle.voxelColors[2][2][3]
        let sourceCenter = try await source.voxelColors[2][2][3]

        #expect(abs(zoomCenter.red - 1.0 / 3.0) < 0.001)
        #expect(abs(zoomCenter.green) < 0.001)
        #expect(abs(zoomCenter.blue) < 0.001)
        #expect(abs(zoomCenter.opacity - 1.0) < 0.001)
        #expect(abs(circleCenter.red) < 0.001)
        #expect(abs(circleCenter.opacity - 1.0) < 0.001)
        #expect(abs(sourceCenter.red) < 0.001)
    }

    @Test
    func codableZoomUsesModifierLuminanceForDepthSampling() async throws {
        let source = try makeSource()
        let white = try await Graphic3D.color(.white, resolution: source.resolution, options: .bit32)
        let black = try await Graphic3D.color(.black, resolution: source.resolution, options: .bit32)
        let effect = CodableGraphic3D.Effect.Modifier.LumaRainbowBlur()
        effect.style.value = .zoom
        effect.radius.value = .fixed(2.5)
        effect.position.value = .fixed(Point3D(x: 3.5, y: 2.5, z: 0.5))
        effect.light.value = .fixed(0.5)
        effect.sampleCount.value = .fixed(1)

        let active = try await effect.render(with: source, modifier: white)
        let masked = try await effect.render(with: source, modifier: black)
        let activeCenter = try await active.voxelColors[2][2][3]
        let maskedCenter = try await masked.voxelColors[2][2][3]

        #expect(abs(activeCenter.red - 1.0 / 3.0) < 0.001)
        #expect(abs(maskedCenter.red) < 0.001)
        #expect(abs(maskedCenter.opacity - 1.0) < 0.001)
    }

    private func makeSource() throws -> Graphic3D {
        var voxels = Array(
            repeating: Array(repeating: Array(repeating: PixelColor.black, count: 7), count: 5),
            count: 5
        )
        voxels[3][2][3] = .white
        return try Graphic3D.voxels(voxels, options: .bit32)
    }
}
