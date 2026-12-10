import AsyncGraphics
import Foundation
import PixelColor
import Spatial
import Testing

struct ColorMap3DTests {
    @Test("Color Map 3D maps black and white to the supplied RGBA endpoints", arguments: [false, true])
    func mapsEndpoints(useWhite: Bool) async throws {
        let background = PixelColor(red: 0.25, green: 0.5, blue: 0.75, opacity: 1.0)
        let foreground = PixelColor(red: 0.875, green: 0.125, blue: 0.375, opacity: 1.0)
        let source = try await Graphic3D.color(useWhite ? .white : .black,
                                               resolution: Size3D(width: 2, height: 2, depth: 2))
        let result = try await source.colorMap(from: background, to: foreground)
        try await expectChannels(result, equalTo: useWhite
            ? [0.875, 0.125, 0.375, 1.0]
            : [0.25, 0.5, 0.75, 1.0])
    }

    @Test("Color Map 3D honors premultiplication for translucent endpoints", arguments: [false, true])
    func honorsPremultiplication(usePureAlpha: Bool) async throws {
        let background = PixelColor(red: 0.8, green: 0.4, blue: 0.2, opacity: 0.5)
        let foreground = PixelColor(red: 0.2, green: 0.6, blue: 0.8, opacity: 0.25)
        let midpoint = PixelColor(red: 0.5, green: 0.5, blue: 0.5, opacity: 1.0)
        let source = try await Graphic3D.color(midpoint, resolution: Size3D(width: 2, height: 2, depth: 2))
        let result = try await source.colorMap(from: background, to: foreground,
                                               options: usePureAlpha ? [.pureAlpha] : [])
        try await expectChannels(result, equalTo: usePureAlpha
            ? [0.5, 0.5, 0.5, 0.375]
            : [0.225, 0.175, 0.15, 0.375])
    }

    private func expectChannels(_ graphic: Graphic3D, equalTo expected: [CGFloat]) async throws {
        let channels = try await graphic.channels
        let expectedCount = 32 // A 2 × 2 × 2 volume with four channels.
        try #require(channels.count == expectedCount)
        for channel in channels.indices {
            let difference = abs(channels[channel] - expected[channel % 4])
            #expect(difference < 0.02)
        }
    }
}
