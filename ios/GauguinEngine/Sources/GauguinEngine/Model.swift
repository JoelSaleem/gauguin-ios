public enum CageAction: String, Codable, Sendable {
    case none = "ACTION_NONE"
    case add = "ACTION_ADD"
    case subtract = "ACTION_SUBTRACT"
    case multiply = "ACTION_MULTIPLY"
    case divide = "ACTION_DIVIDE"
    case singleAllPossibles = "ACTION_SINGLE_ALL_POSSIBLES"
}

public struct Variant: Codable, Sendable, Equatable {
    public let width: Int
    public let height: Int
    public let showOperators: Bool
    public let cageOperation: String
    public let digitSetting: String
    public let singleCageUsage: String
}

public struct Cell: Codable, Sendable, Equatable {
    public let cellNumber: Int
    public let row: Int
    public let column: Int
    public let value: Int
    public let cageId: Int
}

public struct Cage: Codable, Sendable, Equatable {
    public let id: Int
    public let action: CageAction
    public let result: Int
    public let cellNumbers: [Int]
}
