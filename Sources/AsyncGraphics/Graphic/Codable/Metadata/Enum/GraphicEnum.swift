import Foundation

public protocol GraphicEnum: RawRepresentable, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    var name: String { get }
    var catalogNameResource: LocalizedStringResource? { get }
    var index: UInt32 { get }
}

public extension GraphicEnum {
    /// Custom enums can supply literal names without a string catalog.
    var catalogNameResource: LocalizedStringResource? { nil }
}
