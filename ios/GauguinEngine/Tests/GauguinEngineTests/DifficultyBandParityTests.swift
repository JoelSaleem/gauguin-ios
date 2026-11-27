import XCTest
@testable import GauguinEngine

final class DifficultyBandParityTests: XCTestCase {
    func testBandMatchesOracle() throws {
        let rater = try DifficultyRater()
        let fixtures = try Fixtures.all(in: Bundle.module)
        for (i, grid) in fixtures.enumerated() {
            let oracle = grid.difficultyBand.flatMap(DifficultySetting.init(rawValue:))
            let mine = rater.band(for: grid.variant, classicalRating: grid.classicalRating)
            XCTAssertEqual(mine, oracle, "fixture #\(i) \(grid.variant.width)x\(grid.variant.height) \(grid.variant.digitSetting)")
        }
    }
}
