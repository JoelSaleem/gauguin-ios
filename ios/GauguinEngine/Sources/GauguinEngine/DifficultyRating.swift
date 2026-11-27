import Foundation

struct DifficultyGridSize: Codable, Hashable { let width: Int; let height: Int }

struct DifficultyVariantKey: Codable, Hashable {
    let gridSize: DifficultyGridSize
    let showOperators: Bool
    let cageOperation: String
    let digitSetting: String
    let singleCageUsage: String

    init(_ v: Variant) {
        gridSize = DifficultyGridSize(width: v.width, height: v.height)
        showOperators = v.showOperators; cageOperation = v.cageOperation
        digitSetting = v.digitSetting; singleCageUsage = v.singleCageUsage
    }
}

struct GameDifficultyRating: Codable, Equatable {
    let variant: DifficultyVariantKey
    let thresholdEasy: Double
    let thresholdMedium: Double
    let thresholdHard: Double
    let thresholdExtreme: Double

    func band(_ value: Double) -> DifficultySetting {
        if value >= thresholdExtreme { return .extreme }
        if value >= thresholdHard { return .hard }
        if value >= thresholdMedium { return .medium }
        if value >= thresholdEasy { return .easy }
        return .veryEasy
    }
}

public struct DifficultyRater {
    private let byKey: [DifficultyVariantKey: GameDifficultyRating]

    public init() throws { try self.init(bundle: .module) }

    init(bundle: Bundle) throws {
        let url = bundle.url(forResource: "difficulty-ratings", withExtension: "yml")!
        let ratings = try JSONDecoder().decode([GameDifficultyRating].self, from: Data(contentsOf: url))
        byKey = Dictionary(ratings.map { ($0.variant, $0) }, uniquingKeysWith: { a, _ in a })
    }

    func rating(for variant: Variant) -> GameDifficultyRating? { byKey[DifficultyVariantKey(variant)] }
    public func isSupported(_ variant: Variant) -> Bool { rating(for: variant) != nil }

    /// The band for a grid with the given classical rating, or nil if the variant is unsupported.
    public func band(for variant: Variant, classicalRating: Double) -> DifficultySetting? {
        rating(for: variant)?.band(classicalRating)
    }
}
