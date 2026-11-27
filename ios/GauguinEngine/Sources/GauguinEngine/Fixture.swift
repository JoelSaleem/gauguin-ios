import Foundation

public struct FixtureGrid: Codable, Sendable, Equatable {
    public let variant: Variant
    public let cells: [Cell]
    public let cages: [Cage]
    public let classicalRating: Double
    public let difficultyBand: String?

    public init(variant: Variant, cells: [Cell], cages: [Cage],
                classicalRating: Double, difficultyBand: String? = nil) {
        self.variant = variant
        self.cells = cells
        self.cages = cages
        self.classicalRating = classicalRating
        self.difficultyBand = difficultyBand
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
