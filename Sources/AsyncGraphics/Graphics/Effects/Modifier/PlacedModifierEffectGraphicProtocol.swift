import CoreGraphics

public protocol PlacedModifierEffectGraphicProtocol: ModifierEffectGraphicProtocol {
    var placement: GraphicEnumMetadata<Graphic.Placement> { get }
    /// A spatially varying map can magnify source detail independently of placement.
    func requiresFullResolutionSource(at resolution: CGSize) -> Bool

    func render(
        with graphic: Graphic, modifier: Graphic, geometry: Graphic.ModifierGeometry?, options: Graphic.EffectOptions
    ) async throws -> Graphic
}

extension PlacedModifierEffectGraphicProtocol {

    public func requiresFullResolutionSource(at resolution: CGSize) -> Bool { false }

    public func render(with graphic: Graphic, modifier: Graphic, options: Graphic.EffectOptions) async throws -> Graphic {
        try await render(with: graphic, modifier: modifier, geometry: nil, options: options)
    }
}
