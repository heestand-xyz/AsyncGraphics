
protocol CodableGraphicTypeProtocol: GraphicName, RawRepresentable, Codable, Equatable, CaseIterable, Identifiable, Sendable {
    var name: String { get }
    var symbolName: String { get }
    var complexity: GraphicComplexity { get }
}
