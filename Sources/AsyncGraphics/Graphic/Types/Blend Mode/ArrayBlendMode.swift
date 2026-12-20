//
//  Created by Anton Heestand on 2022-04-03.
//

import Foundation

@available(*, deprecated, renamed: "Graphic.MultiBlendMode")
typealias ArrayBlendingMode = Graphic.MultiBlendMode

@available(*, deprecated, renamed: "Graphic.MultiBlendMode")
typealias AGArrayBlendMode = Graphic.MultiBlendMode

extension Graphic {
    
    @EnumMacro
    public enum MultiBlendMode: String, GraphicEnum {
        
        case over
        case under
        case screen
        case lighten
        case darken
        case add
        case addWithAlpha
        case multiply
        case difference
        case differenceWithAlpha
        case subtract
        case subtractWithAlpha
        case maximum
        case minimum
        case gamma
        case power
        case divide
        case average
        
        var rawIndex: Int {
            switch self {
            case .over: return 0
            case .under: return 1
            case .screen: return 18
            case .lighten: return 19
            case .darken: return 20
            case .add: return 2
            case .addWithAlpha: return 3
            case .multiply: return 4
            case .difference: return 5
            case .differenceWithAlpha: return 24
            case .subtract: return 6
            case .subtractWithAlpha: return 7
            case .maximum: return 8
            case .minimum: return 9
            case .gamma: return 10
            case .power: return 11
            case .divide: return 12
            case .average: return 13
            }
        }
    }
}
