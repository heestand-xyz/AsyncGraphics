//
//  Created by Anton Heestand on 2023-11-21.
//

import Foundation

public struct GraphicEnumCase: Codable, Identifiable, Sendable {
    
    public let rawValue: String
    public let name: String
    
    public private(set) var nameResource: LocalizedStringResource?
    public var kanaNameResource: LocalizedStringResource? { nameResource?.kanaNameResource }

    private enum CodingKeys: CodingKey {
        case rawValue, name
    }

    public var id: String {
        rawValue
    }
    
    public init(rawValue: String, name: String, nameResource: LocalizedStringResource? = nil) {
        self.nameResource = nameResource
        self.rawValue = rawValue
        self.name = name
    }
}
