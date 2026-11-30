import Foundation

public struct TraceStep: Codable, Sendable, Equatable {
    public let strategy: String
    public let weight: Int
    public let changed: [Int]
}

public struct HumanTrace: Codable, Sendable, Equatable {
    public let difficulty: Int
    public let success: Bool
    public let usedNishio: Bool
    public let steps: [TraceStep]
}

public struct FixtureGrid: Codable, Sendable, Equatable {
    public let variant: Variant
    public let cells: [Cell]
    public let cages: [Cage]
    public let classicalRating: Double
    public let difficultyBand: String?
    public let humanTrace: HumanTrace?

    public init(variant: Variant, cells: [Cell], cages: [Cage], classicalRating: Double,
                difficultyBand: String? = nil, humanTrace: HumanTrace? = nil) {
        self.variant = variant
        self.cells = cells
        self.cages = cages
        self.classicalRating = classicalRating
        self.difficultyBand = difficultyBand
        self.humanTrace = humanTrace
    }
}

public enum Fixtures {
    /// All fixture grids bundled with the test target.
    public static func all(in bundle: Bundle) throws -> [FixtureGrid] {
        guard let dir = bundle.url(forResource: "Fixtures", withExtension: nil) else {
            return []
        }
        let urls = try FileManager.default
            .contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        let decoder = JSONDecoder()
        return try urls.map { try decoder.decode(FixtureGrid.self, from: Data(contentsOf: $0)) }
    }
}
