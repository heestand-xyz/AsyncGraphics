import Metal
import PixelColor
import TextureMap

extension Graphic {
    private struct TintedMonochromePairUniforms: Uniforms {
        let leadingTint: ColorUniform
        let trailingTint: ColorUniform
        let placement: Int32
    }

    /// Averages each graphic's premultiplied RGB channels to grayscale, then adds the two tinted results.
    /// For display over a live backdrop, multiply the backdrop by the mask using
    /// ordinary multiply blending, then add the foreground using additive blending.
    /// Both outputs are produced in one render pass at the leading graphic's resolution.
    public func tintedMonochromePair(
        with graphic: Graphic,
        leadingTint: PixelColor,
        trailingTint: PixelColor,
        placement: Placement = .fit
    ) async throws -> (foreground: Graphic, backdropMask: Graphic) {
        let maskTexture: MTLTexture = try .empty(resolution: resolution, bits: bits)
        let foreground: Graphic = try await Renderer.render(
            name: "Tinted Monochrome Pair",
            shader: .name("tintedMonochromePair"),
            graphics: [self, graphic],
            uniforms: TintedMonochromePairUniforms(
                leadingTint: leadingTint.uniform,
                trailingTint: trailingTint.uniform,
                placement: Int32(placement.index)
            ),
            options: Renderer.Options(secondaryColorTexture: maskTexture)
        )
        let mask = Graphic(name: "Tinted Monochrome Pair Backdrop Mask", texture: maskTexture, bits: bits, colorSpace: colorSpace)
        return (foreground, mask)
    }
}
